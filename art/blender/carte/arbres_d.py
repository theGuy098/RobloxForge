"""Arbres denses et lobés (refonte de la carte, lot D) : feuillus + conifères « v2 ». Blender 5.3 (bpy).

Usage (depuis la racine du dépôt, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/arbres_d.py -- --fast
    bash tools/blender_run.sh art/blender/carte/arbres_d.py -- --only erable_lobes --no-render

Options après `--` : --only a,b (espèces) · --no-render · --fast (rendu basse qualité, ajustement plus lâche)
                     · --prev chemin.png (aperçu ailleurs que dans art/preview) · --cols N.
Sorties : art/export/carte/arbres_d/Arbre_<espece>_<NN>.glb (+ _LOD1.glb), manifeste.json,
          art/preview/carte/arbres_d.png.
Bibliothèque : art/blender/trees.py (importée, non modifiée).

Principe : feuilles à contour lobé (érable à 5 pointes, ovales, cordées, dentées) en grappes (rosettes)
posées sur des amas aplatis étagés (« plaques ») ; conifères en plaques plumeuses (rangées de lames
double face, dessus clair / dessous sombre) et disques d'aiguilles. Le nombre d'éléments s'ajuste
automatiquement (taille des feuilles M) pour viser ~13 200 triangles (max 14 000) ; le LOD1 vise 30 %.
Pièces : Trunk, Foliage_A (sombre), Foliage_B (clair), Accent. 1 unité = 1 stud, pied en z=0, Z haut.
"""
import json
import math
import os
import random
import sys
import time

import bpy  # noqa: F401
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import trees as T  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
OUT = os.path.join(ROOT, "art", "export", "carte", "arbres_d")
PREVIEW = os.path.join(ROOT, "art", "preview", "carte", "arbres_d.png")
TAU = math.tau
Z = Vector((0, 0, 1))
TARGET = 13200
HARD = 14000
LOD_RATIO = 0.30


# ----------------------------------------------------------------------------------------------
# Primitives
# ----------------------------------------------------------------------------------------------

def dirv(az, el):
    return Vector((math.sin(el) * math.cos(az), math.sin(el) * math.sin(az), math.cos(el)))


def bez(a, b, c, n):
    return [a * (1 - t) ** 2 + b * 2 * (1 - t) * t + c * t * t for t in (i / (n - 1) for i in range(n))]


def tri_up(part, a, b, c, ref):
    """Triangle dont la normale regarde du côté de `ref`."""
    if (b - a).cross(c - a).dot(ref) < 0:
        b, c = c, b
    part.bm.faces.new((part.v(a), part.v(b), part.v(c)))


def dbl(top, bot, a, b, c, ref):
    """Lame double face : dessus (clair) et dessous (sombre) en pièces différentes."""
    tri_up(top, a, b, c, ref)
    tri_up(bot, a, b, c, -ref)


def octa(part, p, s, sy=1.0):
    v = [p + Vector((s, 0, 0)), p + Vector((-s, 0, 0)), p + Vector((0, s, 0)), p + Vector((0, -s, 0)),
         p + Vector((0, 0, s * sy)), p + Vector((0, 0, -s * sy))]
    for i in (0, 1):
        for j in (2, 3):
            for k in (4, 5):
                tri_up(part, v[i], v[j], v[k], (v[i] + v[j] + v[k]) / 3 - p)


def pend(part, p, length, w):
    """Chaton / fruit pendant : bipyramide à 3 côtés (6 triangles)."""
    c = p - Z * length * 0.5
    ring = [p - Z * length * 0.3 + Vector((math.cos(k * TAU / 3), math.sin(k * TAU / 3), 0)) * w for k in range(3)]
    top, bot = p, p - Z * length
    for k in range(3):
        a, b = ring[k], ring[(k + 1) % 3]
        tri_up(part, top, a, b, (top + a + b) / 3 - c)
        tri_up(part, bot, a, b, (bot + a + b) / 3 - c)


# formes de feuilles : contour CCW, ctr = centre d'éventail (None : depuis le premier point)
def _maple():
    tips = [(122, .55), (62, .88), (0, 1.0), (-62, .88), (-122, .55)]
    out = []
    for i, (a, ln) in enumerate(tips):
        out.append((ln * math.sin(math.radians(a)), ln * math.cos(math.radians(a)) - 0.1))
        if i < 4:
            m = math.radians((a + tips[i + 1][0]) / 2)
            out.append((0.40 * math.sin(m), 0.40 * math.cos(m) - 0.1))
    return out


LEAVES = {
    "maple": dict(out=_maple(), ctr=(0, -0.05), closed=False),
    "oval": dict(out=[(0, -1), (.6, -.3), (.56, .5), (0, 1), (-.56, .5), (-.6, -.3)], ctr=None),
    "pointed": dict(out=[(0, -1), (.42, -.4), (.5, .1), (.3, .6), (0, 1.1), (-.3, .6), (-.5, .1), (-.42, -.4)], ctr=None),
    "obovate": dict(out=[(0, -1), (.5, -.2), (.78, .35), (.3, .88), (0, .72), (-.3, .88), (-.78, .35), (-.5, -.2)], ctr=None),
    "toothed": dict(out=[(0, -1), (.26, -.5), (.22, -.2), (.4, -.05), (.26, .3), (.3, .5), (0, 1.1),
                         (-.3, .5), (-.26, .3), (-.4, -.05), (-.22, -.2), (-.26, -.5)], ctr=None),
    "heart": dict(out=[(0, -.7), (.5, -1), (.9, -.35), (.85, .25), (.45, .75), (0, 1), (-.45, .75), (-.85, .25), (-.9, -.35), (-.5, -1)], ctr=None),
}


def _area(L):
    o = L["out"]
    tr = []
    if L["ctr"]:
        c = L["ctr"]
        tr = [(c, o[i], o[i + 1]) for i in range(len(o) - 1)]
    else:
        tr = [(o[0], o[i], o[i + 1]) for i in range(1, len(o) - 1)]
    return sum(abs((b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])) / 2 for a, b, c in tr)


for _L in LEAVES.values():
    _L["ka"] = _area(_L)
    _L["tris"] = len(_L["out"]) - 1 if _L["ctr"] else len(_L["out"]) - 2


def emit_leaf(part, rng, p, nrm, u, s, shape, wid=1.0):
    L = LEAVES[shape]
    w = u.cross(nrm)
    sx = rng.uniform(0.9, 1.12) * wid

    def P(xy):
        f = rng.uniform(0.9, 1.1)
        return part.v(p + (w * xy[0] * sx * f + u * xy[1] * f) * s)

    out = [P(q) for q in L["out"]]
    if L["ctr"]:
        c = part.v(p + (w * L["ctr"][0] + u * L["ctr"][1]) * s)
        tr = [(c, out[i], out[i + 1]) for i in range(len(out) - 1)]
    else:
        tr = [(out[0], out[i], out[i + 1]) for i in range(1, len(out) - 1)]
    a, b, c = tr[0]
    if (b.co - a.co).cross(c.co - a.co).dot(nrm) < 0:
        tr = [(a_, c_, b_) for a_, b_, c_ in tr]
    for t in tr:
        part.bm.faces.new(t)


def rtube(G, pts, radii, sides=8, nl=0, ridge=0.0, twist=0.0, tip=True, noise=0.03):
    """Tube à section cannelée (écorce en relief), vrille optionnelle."""
    part, rb = G.parts["Trunk"], G.rb
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        other = t.cross(side)
        ring = []
        for k in range(sides):
            th = k / sides * TAU
            m = 1.0 + (ridge * math.cos(nl * th + twist * i) if nl else 0.0) + rb.uniform(-noise, noise)
            ring.append(part.v(pts[i] + (side * math.cos(th) + other * math.sin(th)) * max(radii[i], 0.03) * m))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            part.bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if tip:
        top = part.v(pts[-1] + tans[-1] * max(radii[-1], 0.05) * 0.8)
        for k in range(sides):
            part.bm.faces.new((rings[-1][k], rings[-1][(k + 1) % sides], top))


class Gen:
    """Pièces d'un arbre + trois flux aléatoires (squelette indépendant de M et du LOD)."""

    def __init__(self, name, spec, M, lod):
        self.name, self.spec, self.M, self.lod = name, spec, M, lod
        self.rs = random.Random(name + "-sq")
        self.rf = random.Random(f"{name}-fo-{lod}")
        self.rb = random.Random(name + "-ba")
        rgb = lambda k, d: tuple(spec.get(k, d))  # noqa: E731
        self.parts = {
            "Trunk": T.Part("Trunk", rgb("trunk", (112, 80, 52)), smooth=spec.get("bark_smooth", True)),
            "Foliage_A": T.Part("Foliage_A", rgb("a", (40, 110, 40))),
            "Foliage_B": T.Part("Foliage_B", rgb("b", (90, 170, 50))),
            "Accent": T.Part("Accent", rgb("acc", (230, 230, 230))),
        }
        self.plates = []
        self.tips = []

    def sd(self, n):
        return max(4, round(n * 0.55)) if self.lod else n

    def path(self, start, d, L, nseg, trop=0.0, wig=0.1):
        return T.grow(self.rs, start, d, L, 0, 0, nseg, trop, wig)[0]

    def tris(self):
        return {k: p.tris() for k, p in self.parts.items() if not p.empty()}

    def free(self):
        for p in self.parts.values():
            try:
                p.bm.free()
            except Exception:  # noqa: BLE001
                pass


def trunk_radii(pts, R, rtop, flare, H):
    out = []
    for i, p in enumerate(pts):
        t = i / (len(pts) - 1)
        out.append((R + (rtop - R) * t) * (1 + flare * math.exp(-max(p.z, 0) / (R * 1.1))))
    return out


def add_roots(G, R, count, rmul=0.5, reach=(1.2, 1.9), zs=(1.2, 2.0)):
    rs = G.rs
    a0 = rs.uniform(0, TAU)
    for k in range(count):
        a = a0 + k * TAU / count + rs.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        far, z0 = R * rs.uniform(*reach), R * rs.uniform(*zs)
        pts = [d * R * 0.3 + Z * z0, d * (R + far * 0.45) + Z * z0 * 0.32, d * (R + far) + Z * -0.5]
        rtube(G, pts, [R * rmul, R * rmul * 0.6, R * rmul * 0.2], G.sd(5), tip=False, noise=0.05)


# ----------------------------------------------------------------------------------------------
# Feuillus : plaques de feuilles en rosettes
# ----------------------------------------------------------------------------------------------

def add_plate(G, c, rx, rz, k=1.0, core_only=False):
    G.plates.append(dict(c=c, rx=rx, ry=rx * G.rs.uniform(0.92, 1.08), rz=rz, k=k, core=core_only))


def hidden(plates, idx, p):
    for j, o in enumerate(plates):
        if j == idx or o["core"]:
            continue
        q = p - o["c"]
        if (q.x / o["rx"]) ** 2 + (q.y / o["ry"]) ** 2 + (q.z / o["rz"]) ** 2 < 0.70:
            return True
    return False


def foliate(G):
    s, rf = G.spec, G.rf
    A, B, TR = G.parts["Foliage_A"], G.parts["Foliage_B"], G.parts["Trunk"]
    shape = s["leaf"]
    s0 = s["leaf_s"] * G.M
    kc, cover = s.get("cluster", 5), s.get("cover", 1.5)
    ka = LEAVES[shape]["ka"]
    plates = G.plates
    for idx, pl in enumerate(plates):
        c, rx, ry, rz = pl["c"], pl["rx"], pl["ry"], pl["rz"]
        T.lobe_core(A, rf, c, rx * 0.8, ry * 0.8, rz * 0.85)
        if pl["core"]:
            continue
        area = T.ellipsoid_area(rx, ry, rz) * 0.62
        sl = s0 * pl["k"]
        ncl = max(1, round(cover * area / (ka * sl * sl) / kc))
        minr = 0.62 * math.sqrt(area / ncl)
        got = []
        for _ in range(ncl * 14):
            if len(got) >= ncl:
                break
            d = Vector((rf.gauss(0, 1), rf.gauss(0, 1), rf.gauss(0, 1))).normalized()
            nv = Vector((d.x / rx, d.y / ry, d.z / rz))
            if rf.random() > nv.length * min(rx, ry, rz):
                continue
            if d.z < -0.45 and rf.random() < 0.7:
                continue
            p = c + Vector((d.x * rx, d.y * ry, d.z * rz)) * rf.uniform(0.97, 1.04)
            if hidden(plates, idx, p) or any((p - q).length < minr for q, _ in got):
                continue
            got.append((p, nv.normalized()))
        for p, nrm in got:
            g = Vector((0, 0, -1))
            u0 = g - nrm * g.dot(nrm)
            u0 = u0.normalized() if u0.length > 0.2 else nrm.orthogonal().normalized()
            for j in range(kc):
                uj = T.rot_about(u0, nrm, TAU * j / kc + rf.uniform(-0.4, 0.4))
                tl = rf.uniform(0.25, 0.7)
                nj = (nrm * math.cos(tl) - uj * math.sin(tl)).normalized()
                u2 = (uj * math.cos(tl) + nrm * math.sin(tl)).normalized()
                cen = p + uj * sl * rf.uniform(0.5, 1.0)
                part = B if ((nj.z > 0.1 and rf.random() < 0.82) or (nj.z > -0.15 and rf.random() < 0.35)) else A
                emit_leaf(part, rf, cen, nj, u2, sl * rf.uniform(0.82, 1.15), shape, s.get("wid", 1.0))
            if nrm.z < 0.1 and rf.random() < 0.3:
                q = c + (p - c) * 0.15
                T.tube(TR, [q, (q + p) / 2 + Vector((rf.gauss(0, .2), rf.gauss(0, .2), 0)), p], [0.13, 0.09, 0.05], 3)
    acc = s.get("accent")
    if acc:
        ap = G.parts["Accent"]
        real = [p for p in plates if not p["core"]]
        for _ in range(T.pick(rf, acc["n"])):
            pl = rf.choice(real)
            d = Vector((rf.gauss(0, 1), rf.gauss(0, 1), rf.uniform(-1, -0.15))).normalized()
            p = pl["c"] + Vector((d.x * pl["rx"], d.y * pl["ry"], d.z * pl["rz"])) * 0.95
            sz = acc.get("size", 0.4)
            k = acc["kind"]
            if k == "catkin":
                pend(ap, p, sz * 3.2, sz * 0.5)
            elif k == "cone":
                pend(ap, p, sz * 2.0, sz * 0.7)
            else:
                octa(ap, p - Z * sz, sz, 1.0 if k != "bur" else 1.1)


def build_broadleaf(G):
    s, rs = G.spec, G.rs
    P = lambda k, d=None: T.pick(rs, s.get(k, d))  # noqa: E731
    H, R, lean, wig = P("H"), P("R"), s.get("lean", 0.1), s.get("wig", 0.07)
    nlead, fork_h = P("leaders", 1), P("fork_h", 0.3)
    az0 = rs.uniform(0, TAU)
    d0 = Vector((rs.uniform(-1, 1) * lean, rs.uniform(-1, 1) * lean, 1))
    sides, nl, ridge, twist = G.sd(s.get("sides", 12)), s.get("nl", 0), s.get("ridge", 0.0), s.get("twist", 0.0)
    flare = s.get("flare", 1.2)
    ltaper = s.get("ltaper", 0.3)
    strands = []
    if nlead > 1:
        stems = fork_h < 0.08
        Htr = max(H * fork_h, 1.5)
        tp = G.path((0, 0, -0.4), d0, Htr + 0.4, 7, 0.04, wig)
        if not stems:
            rtube(G, tp, trunk_radii(tp, R, R * 0.85, flare, H), sides, nl, ridge, twist, tip=False)
        base = tp[-1]
        for k in range(nlead):
            az = az0 + k * TAU / nlead + rs.uniform(-0.35, 0.35)
            out = Vector((math.cos(az), math.sin(az), 0))
            Ls = H * (1 - fork_h) * rs.uniform(1.0, 1.2)
            sp = s.get("spread", 0.5)
            S = (Vector((0, 0, -0.4)) + out * R * 0.5) if stems else base - Z * min(R * 0.8, Htr * 0.5)
            C = S + out * Ls * sp * 0.6 + Z * Ls * 0.45
            E = S + out * Ls * sp * rs.uniform(0.85, 1.2) + Z * Ls * 0.95
            pts = bez(S, C, E, 9)
            pts = [p + (Vector((rs.gauss(0, wig), rs.gauss(0, wig), 0)) if 0 < i else Vector()) for i, p in enumerate(pts)]
            r0 = (R * rs.uniform(0.62, 0.74)) if not stems else R
            rad = [r0 * (1 - (1 - ltaper) * i / 8) * (1 + (flare * 0.8 * math.exp(-max(p.z, 0) / 1.4) if stems else 0)) for i, p in enumerate(pts)]
            rtube(G, pts, rad, sides, nl, ridge, twist)
            strands.append((pts, rad))
    else:
        tp = G.path((0, 0, -0.4), d0, H + 0.4, 10, s.get("trunk_trop", 0.04), wig)
        rad = trunk_radii(tp, R, R * s.get("taper", 0.4), flare, H)
        rtube(G, tp, rad, sides, nl, ridge, twist)
        strands.append((tp, rad))
    if s.get("roots", 5):
        add_roots(G, R, s.get("roots", 5), s.get("root_mul", 0.55), s.get("root_reach", (1.2, 1.9)))
    nb_total, reach = P("nb"), P("reach")
    et, eb = s.get("elev", (50, 82))
    prof, btrop = s.get("profile", "flat"), s.get("btrop", 0.05)
    plate_r, sq = P("plate"), s.get("squash", 0.45)
    az = rs.uniform(0, TAU)
    for si, (sp, sr) in enumerate(strands):
        nb = max(2, round(nb_total / len(strands)))
        t0 = P("start", 0.35) if len(strands) == 1 else s.get("start_l", 0.25)
        for k in range(nb):
            tn = (k + rs.uniform(0.0, 0.7)) / nb
            pos, _, rad_ = T.sample(sp, sr, t0 + (0.95 - t0) * tn)
            az += 2.4 + rs.uniform(-0.5, 0.5)
            e = math.radians(eb + (et - eb) * tn + rs.uniform(-8, 8))
            d = dirv(az, e)
            f = {"cone": 1.1 - 0.65 * tn, "round": 0.62 + 0.55 * math.sin(math.pi * (0.1 + 0.85 * tn)), "umbrella": 0.8 + 0.3 * tn}.get(prof, 1.0)
            L = reach * f * rs.uniform(0.85, 1.12)
            r0 = max(rad_ * 0.6, 0.15)
            bp, br = T.grow(rs, pos, d, L, r0, r0 * 0.2, 3, btrop, 0.09)
            rtube(G, bp, br, G.sd(5), tip=True, noise=0.05)
            pr = plate_r * min(1.15, 0.55 + 0.6 * f) * rs.uniform(0.88, 1.12)
            dh = Vector((d.x, d.y, 0))
            dh = dh.normalized() if dh.length > 1e-3 else Vector((1, 0, 0))
            add_plate(G, bp[-1] - dh * pr * 0.2 + Z * pr * sq * 0.3, pr, pr * sq)
            for _ in range(T.pick(rs, s.get("nsub", (1, 2)))):
                p2, t2, r2 = T.sample(bp, br, rs.uniform(0.38, 0.85))
                ax = T.rot_about(t2.orthogonal().normalized(), t2, rs.uniform(0, TAU))
                d2 = (T.rot_about(t2, ax, math.radians(rs.uniform(32, 58) * rs.choice((-1, 1)))) + Z * 0.25).normalized()
                L2 = L * T.pick(rs, s.get("sublen", (0.42, 0.6)))
                sp2, sr2 = T.grow(rs, p2, d2, L2, r2 * 0.66, r2 * 0.16, 2, btrop, 0.1)
                rtube(G, sp2, sr2, G.sd(4), tip=True, noise=0.04)
                pr2 = pr * 0.72
                add_plate(G, sp2[-1] + Z * pr2 * sq * 0.3, pr2, pr2 * sq, k=0.95)
            if rs.random() < s.get("fill", 0.3):
                p3, _, _ = T.sample(bp, br, 0.55)
                add_plate(G, p3 + Z * pr * sq * 0.2, pr * 0.7, pr * sq * 0.7)
        top = sp[-1]
        pt = plate_r * s.get("top_k", 1.0)
        add_plate(G, top + Z * pt * sq * 0.35, pt, pt * sq)
    real = [p for p in G.plates]
    cc = sum((p["c"] for p in real), Vector()) / len(real)
    rr = max(1.0, sum(math.hypot(p["c"].x - cc.x, p["c"].y - cc.y) for p in real) / len(real))
    add_plate(G, cc + Z * 0.5, rr * 0.9, rr * 0.55, core_only=True)
    foliate(G)


# ----------------------------------------------------------------------------------------------
# Conifères : plaques plumeuses et disques d'aiguilles
# ----------------------------------------------------------------------------------------------

def spray(G, pts, wmax, rows=8, ang=58.0, droop=0.4, snow=0.0, curtain=0.0, w2=0.8, flat=False):
    A, B, AC = G.parts["Foliage_A"], G.parts["Foliage_B"], G.parts["Accent"]
    rf = G.rf
    nrows = max(3, round(rows / G.M))
    n = len(pts)
    zero = [0.0] * n
    step = sum((pts[i + 1] - pts[i]).length for i in range(n - 1)) / nrows
    rib = []
    for i in range(nrows):
        t = (i + 0.5) / nrows
        Pc, d, _ = T.sample(pts, zero, t)
        nrm = Z - d * Z.dot(d)
        nrm = (d.orthogonal() if nrm.length < 0.2 else nrm).normalized()
        if nrm.z < 0:
            nrm = -nrm
        side = d.cross(nrm).normalized()
        W = wmax * math.sin(math.pi * (0.1 + 0.8 * t)) ** 0.8
        for sg in (-1, 1):
            a = math.radians(ang + rf.uniform(-9, 9))
            db = d * math.cos(a) + side * sg * math.sin(a)
            Wt = W * rf.uniform(0.85, 1.12)
            tip = Pc + db * Wt - Z * (droop * Wt * rf.uniform(0.55, 1.2)) + nrm * rf.uniform(-0.05, 0.1) * Wt
            dbl(B, A, Pc - d * step * 0.6, tip, Pc + d * step * 0.55, nrm)
            if w2 > 0:
                a2 = math.radians(ang + 14 + rf.uniform(-8, 8))
                db2 = d * math.cos(a2) + side * sg * math.sin(a2)
                tip2 = Pc + d * step * 0.5 + db2 * Wt * w2 - Z * (droop * Wt * w2 + Wt * 0.22) - nrm * 0.1
                b0, b1 = Pc - d * step * 0.1 - nrm * 0.1, Pc + d * step * 0.9 - nrm * 0.1
                tri_up(A, b0, tip2, b1, nrm)
                tri_up(A, b0, tip2, b1, -nrm)
            if curtain and rf.random() < curtain:
                ln = Wt * rf.uniform(0.5, 1.1)
                q = tip
                tri_up(A, q - side * 0.2, q + side * 0.2, q - Z * ln + db * 0.1, db)
                tri_up(A, q - side * 0.2, q + side * 0.2, q - Z * ln + db * 0.1, -db)
        if i == nrows - 1:
            G.tips.append(Pc + side * W * 0.5 - Z * W * droop)
        rib.append((Pc, side, nrm, W))
    Pe, de, _ = T.sample(pts, zero, 0.999)
    nrm = (Z - de * Z.dot(de))
    nrm = (nrm.normalized() if nrm.length > 0.2 else Z)
    side = de.cross(nrm).normalized()
    dbl(B, A, Pe - side * step * 0.5, Pe + de * wmax * 0.5 - Z * droop * wmax * 0.2, Pe + side * step * 0.5, nrm)
    if snow:
        for i in range(len(rib) - 1):
            if rf.random() > snow:
                continue
            (P1, s1, n1, W1), (P2, s2, n2, W2) = rib[i], rib[i + 1]
            h1, h2 = W1 * rf.uniform(0.3, 0.55), W2 * rf.uniform(0.3, 0.55)
            o = nrm * 0.18
            tri_up(AC, P1 - s1 * h1 + o, P1 + s1 * h1 + o, P2 + s2 * h2 + o, Z)
            tri_up(AC, P1 - s1 * h1 + o, P2 + s2 * h2 + o, P2 - s2 * h2 + o, Z)


def radial(G, c, Rr, nb=20, droop=0.5, dome=0.35, rings=2):
    rings = 1 if G.lod else rings
    A, B = G.parts["Foliage_A"], G.parts["Foliage_B"]
    rf = G.rf
    nb = max(6, round(nb / G.M))
    for ring in range(rings):
        rr = Rr * (1 - 0.4 * ring)
        zz = c.z + ring * Rr * 0.14
        for k in range(nb):
            az = (k + 0.5 * ring) / nb * TAU + rf.uniform(-0.08, 0.08)
            half = TAU / nb * 0.85
            r0 = rr * 0.2
            b0 = Vector((c.x + math.cos(az - half) * r0, c.y + math.sin(az - half) * r0, zz + dome * Rr * 0.35))
            b1 = Vector((c.x + math.cos(az + half) * r0, c.y + math.sin(az + half) * r0, zz + dome * Rr * 0.35))
            u = rf.uniform(0.85, 1.12)
            tip = Vector((c.x + math.cos(az) * rr * u, c.y + math.sin(az) * rr * u, zz + Rr * (dome * 0.4 - droop * u * u * 0.55)))
            dbl(B, A, b0, tip, b1, Z)
    G.tips.append(c + Vector((rf.uniform(-1, 1), rf.uniform(-1, 1), -Rr * 0.3)))


def top_spike(G, p, L, w=0.55, n=6):
    A, B = G.parts["Foliage_A"], G.parts["Foliage_B"]
    for k in range(n):
        a1, a2 = k / n * TAU, (k + 1) / n * TAU
        o1, o2 = Vector((math.cos(a1), math.sin(a1), 0)), Vector((math.cos(a2), math.sin(a2), 0))
        tip = p + Z * L + (o1 + o2) * 0.1 * L
        dbl(B, A, p + o1 * w, tip, p + o2 * w, o1 + o2)


def core_cone(G, c, r, h, n=8):
    A = G.parts["Foliage_A"]
    ring = [c + Vector((math.cos(k * TAU / n) * r, math.sin(k * TAU / n) * r, -h * 0.25)) for k in range(n)]
    apex = c + Z * h
    for k in range(n):
        a, b = ring[k], ring[(k + 1) % n]
        tri_up(A, apex, a, b, (apex + a + b) / 3 - c)


def build_conifer(G):
    s, rs = G.spec, G.rs
    P = lambda k, d=None: T.pick(rs, s.get(k, d))  # noqa: E731
    H, R = P("H"), P("R")
    lean = s.get("lean", 0.04)
    azl = rs.uniform(0, TAU)
    d0 = Vector((math.cos(azl) * lean, math.sin(azl) * lean, 1))
    stems = s.get("stems", 0)
    sides, nl, ridge, twist = G.sd(s.get("sides", 14)), s.get("nl", 7), s.get("ridge", 0.1), s.get("twist", 0.0)
    flare = s.get("flare", 0.9)
    if stems:
        Hs = s.get("stem_h", 7.0)
        for k in range(stems):
            az = k * TAU / stems + rs.uniform(-0.3, 0.3)
            out = Vector((math.cos(az), math.sin(az), 0))
            S = out * R * 0.55 + Vector((0, 0, -0.4))
            E = out * R * rs.uniform(0.05, 0.3) + Z * Hs + Vector((rs.gauss(0, 0.5), rs.gauss(0, 0.5), 0))
            pts = bez(S, (S + E) / 2 + out * R * 0.3, E, 7)
            rad = [R * 0.52 * (1 + flare * math.exp(-max(p.z, 0) / 1.5)) * (1 - 0.25 * i / 6) for i, p in enumerate(pts)]
            rtube(G, pts, rad, sides, nl, ridge, twist, tip=False)
        tp = [Vector((0, 0, -0.4)), Vector((0, 0, Hs * 0.5)), Vector((0, 0, Hs)), Vector((0, 0, H * 0.5)), Vector((0, 0, H))]
        tr = [R * 0.5] * 5
    else:
        bend = s.get("bend", 0.0)
        tp = G.path((0, 0, -0.4), d0, H + 0.4, 12, 0.0, s.get("wig", 0.03))
        if bend:
            tp = [p + Vector((math.cos(azl), math.sin(azl), 0)) * bend * (p.z / H) ** 2 * H * 0.3 for p in tp]
        tr = [R * (1 - (1 - s.get("taper", 0.12)) * i / (len(tp) - 1)) * (1 + flare * math.exp(-max(p.z, 0) / (R * 1.2))) for i, p in enumerate(tp)]
        rtube(G, tp, tr, sides, nl, ridge, twist, tip=True)
    add_roots(G, R, s.get("roots", 5), 0.5)
    ntier, z0 = P("tiers"), H * P("start")
    sp = s.get("spray")
    rad_cfg = s.get("radial")
    wind = s.get("wind")
    zero = [0.0] * len(tp)
    az_off = rs.uniform(0, TAU)
    for i in range(ntier):
        t = i / max(ntier - 1, 1)
        z = z0 + (H * 0.97 - z0) * t + rs.uniform(-0.15, 0.15)
        p, _, _ = T.sample(tp, zero, min(0.999, (z + 0.4) / (H + 0.4)))
        p = Vector((p.x, p.y, z))
        nb = P("nb")
        nb = max(2, round(nb * (1 - 0.45 * t) * (0.62 if G.lod else 1.0)))
        rr = s["reach0"] * (1 - t) ** s.get("pw", 0.8) + s.get("rmin", 0.8)
        et, eb = s.get("elev", (55, 84))
        e = math.radians(eb + (et - eb) * t)
        az_off += 2.4
        if s.get("core", True):
            core_cone(G, Vector((p.x, p.y, z)), rr * 0.45, s.get("tier_h", 2.6) * (1 - 0.3 * t))
        for k in range(nb):
            az = az_off + k * TAU / nb + rs.uniform(-0.3, 0.3)
            Lm = rr * rs.uniform(0.85, 1.1)
            if wind:
                dw = math.cos(az - wind[0])
                if dw > 0.2:
                    Lm *= 1 - 0.55 * wind[1] * dw
                    if rs.random() < 0.5 * wind[1]:
                        continue
            d = dirv(az, e + rs.uniform(-0.1, 0.1))
            bp, br = T.grow(rs, p, d, Lm, max(tr[0] * 0.18, 0.15), 0.08, 4, s.get("btrop", -0.03), 0.05)
            rtube(G, bp, br, G.sd(5), tip=True, noise=0.04)
            if sp:
                t0 = sp.get("t0", 0.3)
                rach = [T.sample(bp, [0.0] * len(bp), t0 + (1 - t0) * j / 4)[0] for j in range(5)]
                spray(G, rach, sp["w"] * Lm, sp.get("rows", 8), sp.get("ang", 58), sp.get("droop", 0.4), sp.get("snow", 0.0), sp.get("curtain", 0.0), flat=sp.get("flat", False))
                for _ in range(min(T.pick(rs, sp.get("subs", (2, 3))), 1 if G.lod else 9)):
                    ts = rs.uniform(0.4, 0.8)
                    ps, d1, _ = T.sample(bp, [0.0] * len(bp), ts)
                    nrm = (Z - d1 * Z.dot(d1))
                    nrm = nrm.normalized() if nrm.length > 0.2 else Z
                    ds = T.rot_about(d1, nrm, math.radians(rs.uniform(35, 55) * rs.choice((-1, 1))))
                    Ls = Lm * 0.5 * (1.05 - ts)
                    sub = [ps, ps + ds * Ls * 0.5 - Z * Ls * 0.04, ps + ds * Ls - Z * Ls * 0.12]
                    spray(G, sub, sp["w"] * Lm * 0.7, max(5, sp.get("rows", 8) - 2), sp.get("ang", 58), sp.get("droop", 0.4), sp.get("snow", 0.0), sp.get("curtain", 0.0))
            if rad_cfg:
                for tt, kk in rad_cfg.get("at", ((1.0, 1.0), (0.6, 0.55))):
                    q, _, _ = T.sample(bp, [0.0] * len(bp), tt)
                    radial(G, q + Z * 0.2, rad_cfg["R"] * kk * (0.55 + 0.6 * (1 - t)), rad_cfg.get("nb", 20), rad_cfg.get("droop", 0.5), rad_cfg.get("dome", 0.35))
        if s.get("hub"):
            radial(G, Vector((p.x, p.y, z + 0.3)), s["hub"] * (0.45 + 0.7 * (1 - t)), 18, 0.3, 0.3)
    top = tp[-1]
    radial(G, top - Z * 0.8, s.get("top_r", 1.8), 12, 0.3, 0.3)
    top_spike(G, top - Z * 0.5, s.get("top_h", 3.0))
    acc = s.get("accent")
    if acc and G.tips:
        ap, rf = G.parts["Accent"], G.rf
        for _ in range(T.pick(rf, acc["n"])):
            q = rf.choice(G.tips)
            if acc["kind"] == "cone":
                pend(ap, q, 1.5, 0.35)
            elif acc["kind"] == "berry":
                octa(ap, q - Z * 0.3, 0.26)
            else:  # glaçons
                pend(ap, q, rf.uniform(1.0, 2.2), 0.12)


# ----------------------------------------------------------------------------------------------
# Catalogue
# ----------------------------------------------------------------------------------------------

BR = build_broadleaf
CO = build_conifer
SPECIES = {
    "erable_lobes": dict(
        builder=BR, H=(20, 23), R=(1.5, 1.8), flare=0.7, nl=3, ridge=0.1, sides=12, lean=0.1, nb=(8, 9), start=(0.3, 0.38),
        elev=(52, 82), reach=(7.5, 9), profile="flat", plate=(4.2, 4.8), squash=0.5, nsub=(0, 1), fill=0.2, spread=0.38,
        leaf="maple", leaf_s=1.05, cluster=5, cover=1.5, trunk=(190, 140, 80), a=(30, 140, 20), b=(60, 200, 30),
        biomes=["foret_feuillus", "prairie_vallonnee", "bocage_agricole", "vallee_fluviale"],
        notes="érable à 5 lobes pointus (vert saturé de la photo) : v1 tronc fourchu en V, v2 tronc droit en pyramide d'étages, v3 trois maîtres-brins",
        vars=[dict(leaders=2, fork_h=(0.24, 0.3)), dict(leaders=1, nb=(9, 10), profile="cone", elev=(48, 84), reach=(6.5, 8), plate=(4.6, 5.2), start=(0.28, 0.34), H=(21, 24)),
              dict(leaders=3, fork_h=(0.2, 0.26), nb=(7, 8), spread=0.42)]),
    "aulne": dict(
        builder=BR, H=(17, 20), R=(1.0, 1.25), flare=0.9, nl=4, ridge=0.08, sides=10, lean=0.12, nb=(9, 10), start=(0.28, 0.36),
        elev=(40, 76), reach=(5.5, 6.5), profile="cone", plate=(3.8, 4.4), squash=0.55, nsub=(1, 2), fill=0.4,
        leaf="obovate", leaf_s=0.95, cluster=5, cover=1.6, trunk=(84, 66, 56), a=(22, 84, 42), b=(64, 140, 56), acc=(70, 46, 34),
        accent=dict(kind="cone", n=(36, 44), size=0.3), biomes=["vallee_fluviale", "marais_tempere", "foret_feuillus"],
        notes="houppier pyramidal sombre, feuilles obovales échancrées, petits cônes en Accent ; v2 à trois troncs de cépée",
        vars=[dict(leaders=1), dict(leaders=3, fork_h=(0.12, 0.16), spread=0.3, H=(18, 21))]),
    "chataignier": dict(
        builder=BR, H=(20, 24), R=(2.2, 2.6), flare=1.0, nl=5, ridge=0.2, twist=0.45, sides=20, lean=0.08, nb=(8, 9), start=(0.34, 0.42),
        elev=(52, 84), reach=(9, 11), profile="round", plate=(5.8, 6.6), squash=0.5, nsub=(1, 2), fill=0.35, bark_smooth=False,
        leaf="toothed", leaf_s=1.25, cluster=4, cover=1.5, trunk=(112, 86, 62), a=(40, 92, 34), b=(100, 156, 44), acc=(170, 196, 64),
        accent=dict(kind="bur", n=(22, 28), size=0.45), biomes=["foret_feuillus", "bocage_agricole", "prairie_vallonnee"],
        notes="gros tronc à écorce vrillée en relief, houppier massif, longues feuilles dentées, bogues en Accent",
        vars=[dict(leaders=1), dict(leaders=2, fork_h=(0.3, 0.38), spread=0.4)]),
    "charme": dict(
        builder=BR, H=(17, 20), R=(1.4, 1.7), flare=0.8, nl=5, ridge=0.24, sides=20, lean=0.06, nb=(9, 10), start=(0.3, 0.38),
        elev=(40, 74), reach=(6, 7), profile="round", plate=(4.2, 4.8), squash=0.6, nsub=(1, 2), fill=0.45, bark_smooth=False,
        leaf="pointed", leaf_s=0.9, cluster=5, cover=1.6, trunk=(142, 130, 118), a=(40, 104, 44), b=(100, 164, 56),
        biomes=["foret_feuillus", "bocage_agricole"], notes="tronc musclé cannelé gris, houppier ovale dense, petites feuilles pointues",
        vars=[dict(leaders=1), dict(leaders=2, fork_h=(0.36, 0.44), spread=0.3)]),
    "cognassier": dict(
        builder=BR, H=(8, 10), R=(1.0, 1.3), flare=1.2, nl=3, ridge=0.12, sides=10, lean=0.4, wig=0.14, nb=(6, 7), start=(0.3, 0.4),
        elev=(50, 80), reach=(4.2, 5), profile="round", plate=(3.0, 3.5), squash=0.55, nsub=(1, 2), fill=0.35, leaders=3, fork_h=(0.2, 0.28), spread=0.55,
        leaf="pointed", leaf_s=1.1, wid=1.15, cluster=4, cover=1.5, trunk=(120, 92, 70), a=(78, 112, 74), b=(150, 180, 110), acc=(236, 198, 52),
        accent=dict(kind="quince", n=(14, 18), size=0.6), biomes=["bocage_agricole", "prairie_vallonnee", "oasis"],
        notes="petit arbre tordu à trois maîtres-brins, grandes feuilles gris-vert, coings dorés en Accent",
        vars=[dict(), dict(leaders=2, lean=0.55, H=(8.5, 10.5))]),
    "noisetier_arbre": dict(
        builder=BR, H=(12, 14), R=(0.55, 0.7), flare=0.6, nl=0, sides=8, lean=0.05, wig=0.08, nb=(8, 9), start_l=0.3,
        elev=(36, 70), reach=(4.5, 5.5), profile="round", plate=(3.6, 4.2), squash=0.55, nsub=(1, 2), fill=0.4, leaders=5, fork_h=0.0, spread=0.55, roots=0,
        leaf="heart", leaf_s=1.15, cluster=4, cover=1.5, trunk=(150, 118, 86), a=(46, 112, 48), b=(112, 172, 68), acc=(222, 206, 120),
        accent=dict(kind="catkin", n=(30, 38), size=0.28), biomes=["foret_feuillus", "bocage_agricole", "lande_bruyere"],
        notes="cépée arborescente en vase de cinq tiges, grandes feuilles cordées, chatons pendants en Accent",
        vars=[dict(leaders=5), dict(leaders=4, H=(13, 15), spread=0.45)]),
    "pin_noir_v2": dict(
        builder=CO, H=(26, 30), R=(1.4, 1.7), flare=1.1, nl=6, ridge=0.18, twist=0.15, sides=18, bark_smooth=False, start=(0.42, 0.48), tiers=8, nb=(4, 5),
        reach0=9.0, pw=0.6, rmin=2.5, elev=(52, 84), btrop=-0.02, tier_h=2.5, core=True, radial=dict(R=3.2, nb=22, droop=0.5, dome=0.4),
        top_r=2.0, top_h=3.0, trunk=(66, 54, 48), a=(18, 58, 40), b=(72, 124, 60), acc=(124, 84, 52), accent=dict(kind="cone", n=(10, 14)),
        biomes=["taiga", "foret_coniferes", "hauts_pics_enneiges"],
        notes="fût sombre profondément cannelé et nu sur le bas, houppier en disques d'aiguilles étagés ; v2 penché par le vent ; cônes en Accent",
        vars=[dict(), dict(lean=0.14, bend=0.6, tiers=7, reach0=10)]),
    "if_millenaire_v2": dict(
        builder=CO, H=(15, 18), R=(2.6, 3.0), flare=0.8, nl=5, ridge=0.28, sides=20, bark_smooth=False, stems=5, stem_h=6.5, start=(0.3, 0.36), tiers=6,
        nb=(6, 7), reach0=8.5, pw=0.5, rmin=3.0, elev=(70, 88), btrop=-0.02, tier_h=2.6, core=True,
        spray=dict(w=0.45, rows=8, ang=62, droop=0.55, curtain=0.35, subs=(2, 3)), hub=4.5, top_r=3.5, top_h=2.0,
        trunk=(108, 58, 46), a=(14, 48, 34), b=(44, 92, 54), acc=(204, 44, 44), accent=dict(kind="berry", n=(30, 40)),
        biomes=["foret_coniferes", "bois_feerique", "champ_bataille_ancien"],
        notes="tronc massif de cinq fûts cannelés soudés et branches basses visibles, dôme étagé de plaques retombantes ; baies rouges en Accent",
        vars=[dict(), dict(stems=4, H=(16, 19), tiers=7, R=(2.4, 2.8))]),
    "cedre_etage_v2": dict(
        builder=CO, H=(24, 28), R=(1.6, 1.9), flare=1.0, nl=6, ridge=0.12, sides=16, start=(0.26, 0.3), tiers=7, nb=(6, 7), reach0=11.5, pw=0.55,
        rmin=4.0, elev=(82, 89), btrop=-0.01, tier_h=1.8, core=True, spray=dict(w=0.5, rows=9, ang=72, droop=0.12, subs=(3, 3), t0=0.28),
        hub=3.4, top_r=2.4, top_h=3.0, trunk=(112, 80, 60), a=(32, 82, 80), b=(92, 150, 138), acc=(130, 96, 66), accent=dict(kind="cone", n=(8, 10)),
        biomes=["foret_coniferes", "taiga", "fjords"],
        notes="sept étages de grandes plaques plates en pagode, troncs et charpentières visibles entre les étages ; cônes en Accent",
        vars=[dict(), dict(tiers=6, reach0=12.5, H=(23, 27), lean=0.08)]),
    "sapin_givre_v2": dict(
        builder=CO, H=(28, 33), R=(1.2, 1.45), flare=0.9, nl=7, ridge=0.1, sides=14, start=(0.1, 0.14), tiers=13, nb=(5, 6), reach0=8.2, pw=0.9, rmin=0.8,
        elev=(60, 84), btrop=-0.05, tier_h=3.0, core=True, spray=dict(w=0.4, rows=8, ang=50, droop=0.6, snow=0.8, subs=(2, 2)),
        top_r=1.4, top_h=3.2, trunk=(92, 66, 54), a=(22, 62, 56), b=(70, 128, 112), acc=(240, 246, 252), accent=dict(kind="ice", n=(14, 20)),
        biomes=["foret_givree", "taiga", "glacier", "hauts_pics_enneiges"],
        notes="plaques plumeuses retombantes chargées de neige (Accent = neige et glaçons, pièce claire à ne pas teinter en vert)",
        vars=[dict(), dict(H=(30, 35), tiers=14, reach0=7.4)]),
    "epicea_tempete_v2": dict(
        builder=CO, H=(30, 36), R=(1.1, 1.35), flare=0.9, nl=7, ridge=0.1, sides=14, start=(0.1, 0.14), tiers=15, nb=(5, 6), reach0=6.4, pw=0.8, rmin=0.8,
        elev=(52, 80), btrop=-0.04, tier_h=3.0, core=True, lean=0.12, bend=0.5, wind=(None, 0.9),
        spray=dict(w=0.34, rows=7, ang=42, droop=0.9, curtain=0.4, subs=(2, 3)), top_r=1.3, top_h=3.0,
        trunk=(88, 62, 46), a=(28, 62, 54), b=(60, 108, 90), acc=(110, 78, 52), accent=dict(kind="cone", n=(14, 18)),
        biomes=["taiga", "fjords", "toundra", "cote_rocheuse"],
        notes="épicéa fouetté par la tempête : branches rejetées sous le vent, rideaux d'aiguilles retombants, tronc courbé ; cônes en Accent",
        vars=[dict(), dict(H=(28, 33), bend=0.8, tiers=14)]),
}


def make_spec(sid, var):
    spec = dict(SPECIES[sid])
    spec.update(spec["vars"][var - 1])
    if spec.get("wind") and spec["wind"][0] is None:
        spec["wind"] = (random.Random(f"{sid}-{var}-wind").uniform(0, TAU), spec["wind"][1])
    return spec


def build(sid, var, M, lod=False):
    spec = make_spec(sid, var)
    G = Gen(f"Arbre_{sid}_{var:02d}", spec, M, lod)
    spec["builder"](G)
    return G


def fit(sid, var, target, lod, tol, M0=1.0, hard=None):
    M, hist, best = M0, [], None
    for _ in range(9):
        G = build(sid, var, M, lod)
        t = sum(G.tris().values())
        G.free()
        hist.append((M, t))
        ok = abs(t - target) / target < tol and (hard is None or t <= hard)
        if ok:
            return M, t
        p = 1.6
        if len(hist) >= 2 and hist[-1][1] != hist[-2][1] and hist[-1][0] != hist[-2][0]:
            p = min(3.0, max(0.5, math.log(hist[-2][1] / hist[-1][1]) / math.log(hist[-1][0] / hist[-2][0])))
        M *= (t / target) ** (1 / p)
    while hard is not None and t > hard:
        M *= 1.03
        G = build(sid, var, M, lod)
        t = sum(G.tris().values())
        G.free()
    return M, t


def bbox(parts):
    pts = [v.co for p in parts.values() for v in p.bm.verts]
    xs, ys, zs = [q.x for q in pts], [q.y for q in pts], [q.z for q in pts]
    return {"largeur": max(xs) - min(xs), "profondeur": max(ys) - min(ys), "hauteur": max(zs), "pied": min(zs)}


def export(parts, name, path):
    T.reset()
    T.instantiate(parts, name)
    T.export_glb(path)


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = set(a[a.index("--only") + 1].split(",")) if "--only" in a else None
    no_render, fast = "--no-render" in a, "--fast" in a
    prev = a[a.index("--prev") + 1] if "--prev" in a else PREVIEW
    cols = int(a[a.index("--cols") + 1]) if "--cols" in a else 6
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(prev), exist_ok=True)
    t0 = time.time()
    models, jobs = [], []
    tol = 0.05 if fast else 0.025
    for sid, spec in SPECIES.items():
        if only and sid not in only:
            continue
        for var in range(1, len(spec["vars"]) + 1):
            name = f"Arbre_{sid}_{var:02d}"
            M, tot = fit(sid, var, TARGET, False, tol, 1.0, HARD)
            G = build(sid, var, M)
            tris = G.tris()
            total = sum(tris.values())
            assert total <= HARD and max(tris.values()) <= 10000, f"{name} : {tris}"
            box = bbox(G.parts)
            colors = {k: list(p.rgb) for k, p in G.parts.items() if not p.empty()}
            export(G.parts, name, os.path.join(OUT, name + ".glb"))
            ML, lt = fit(sid, var, total * LOD_RATIO, True, 0.08, M * 1.8)
            L = build(sid, var, ML, True)
            ltris = L.tris()
            export(L.parts, name + "_LOD1", os.path.join(OUT, name + "_LOD1.glb"))
            models.append({
                "nom": name, "fichier": name + ".glb", "lod_fichier": name + "_LOD1.glb", "espece": sid, "variante": var,
                "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(ltris.values()), **ltris},
                "taille": [round(box["largeur"], 1), round(box["hauteur"], 1), round(box["profondeur"], 1)],
                "couleurs_defaut": colors, "biomes": spec["biomes"], "notes": spec["notes"],
            })
            jobs.append((sid, var, M))
            print(f"{name:30s} {total:6d} tris (LOD1 {sum(ltris.values()):5d} = {sum(ltris.values()) / total:.0%})  M={M:.2f}  h={box['hauteur']:5.1f} l={box['largeur']:5.1f}  {tris}", flush=True)
    if not models:
        print("aucun modèle")
        return
    path = os.path.join(OUT, "manifeste.json")
    old = []
    if only and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = [m for m in json.load(f)["modeles"] if m["espece"] not in only]
    data = {
        "version": 1,
        "unite": "1 unité = 1 stud ; taille = [largeur X, hauteur Y, profondeur Z] en axes Roblox/GLB (Y haut) ; pied en (0,0,0)",
        "pieces": {"Trunk": "bois, écorce en relief", "Foliage_A": "feuillage sombre (dessous)", "Foliage_B": "feuillage clair (dessus)",
                   "Accent": "fruits, bogues, chatons, cônes, baies ; neige et glaçons pour sapin_givre_v2"},
        "modeles": sorted(old + models, key=lambda m: m["nom"]),
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    tm = [m["triangles"]["total"] for m in data["modeles"]]
    print(f"== {len(data['modeles'])} modèles, triangles max {max(tm)}  ({time.time() - t0:.0f} s)", flush=True)
    if no_render:
        return
    Mmap = {(s, v): m for s, v, m in jobs}
    sel = [(s, 1) for s in SPECIES if (s, 1) in Mmap] + [(s, v) for s, v in Mmap if s == "erable_lobes" and v == 2]
    if only:
        sel = [(s, v) for s, v in Mmap]
    items = [(build(s, v, Mmap[(s, v)]).parts, f"{s}_{v:02d}") for s, v in sel]
    T.render_grid(prev, items, cols=min(cols, len(items)), res=(1600, 900), samples=24, view_elev=int(a[a.index('--elev') + 1]) if '--elev' in a else 12)
    print("aperçu", prev, f"({time.time() - t0:.0f} s)")


if __name__ == "__main__":
    main()
