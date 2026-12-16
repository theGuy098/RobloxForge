"""Arbres de climats froids et de montagne (refonte de la carte, lot B). Blender 5.3 (bpy).

Usage (depuis la racine du dépôt, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/arbres_b.py -- --fast
    bash tools/blender_run.sh art/blender/carte/arbres_b.py -- --only pin_noir,if_millenaire --no-render

Options après `--` : --only a,b (espèces) · --no-render · --fast (aperçu basse qualité).
Sorties : art/export/carte/arbres_b/Arbre_<espece>_<NN>.glb (+ _LOD1.glb), manifeste.json,
          art/preview/carte/arbres_b.png.
Bibliothèque : art/blender/trees.py (importée, non modifiée) : Part, grow, sample, tube, lobe_core,
instantiate, export_glb, render_grid.

Pièces (une couleur uniforme chacune) : Trunk, Foliage_A (sombre, dessous), Foliage_B (clair, dessus),
Accent (neige, baies, cônes, givre : voir `accent` par espèce), Glow (cristal bleuté discret).
1 unité = 1 stud, pied en (0, 0, 0), Z vers le haut. Graine par modèle : random.Random("<nom>-...").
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
sys.path.insert(0, os.path.dirname(HERE))
import trees as T  # noqa: E402  (bibliothèque partagée, non modifiée)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
OUT = os.path.join(ROOT, "art", "export", "carte", "arbres_b")
PREVIEW = os.path.join(ROOT, "art", "preview", "carte", "arbres_b.png")
TAU = math.tau
Z = Vector((0, 0, 1))
MODEL_BUDGET = 20000
PART_BUDGET = 10000
LOD_Q = 0.3


# ----------------------------------------------------------------------------------------------
# Primitives : faces orientées, pointes, écorce
# ----------------------------------------------------------------------------------------------


def oface(part, pts, inside):
    """Face dont la normale s'éloigne du point `inside` (backface culling correct sans double face)."""
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
    c = sum(pts, Vector()) / len(pts)
    vs = [part.v(p) for p in pts]
    if n.dot(c - inside) < 0:
        vs.reverse()
    part.bm.faces.new(vs)


def spike(part, rng, p, d, length, w):
    """Pointe (pyramide de 3 faces sans base) : aiguille, écaille, pointe de glace."""
    d = Vector(d).normalized()
    u, v = T.frame(d)
    a = rng.uniform(0, TAU)
    u, v = u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a)
    b = [p + (u * math.cos(k * TAU / 3) + v * math.sin(k * TAU / 3)) * w for k in range(3)]
    tip = p + d * length
    inside = p + d * length * 0.2
    for k in range(3):
        oface(part, (b[k], b[(k + 1) % 3], tip), inside)


def crystal(body, tip_part, rng, p, d, length, w, sides=6):
    """Cristal prismatique : fût en `body`, pointe en `tip_part`."""
    d = Vector(d).normalized()
    u, v = T.frame(d)
    ring0 = [p + (u * math.cos(k * TAU / sides) + v * math.sin(k * TAU / sides)) * w for k in range(sides)]
    ring1 = [p + d * length * 0.64 + (u * math.cos(k * TAU / sides) + v * math.sin(k * TAU / sides)) * w * rng.uniform(0.82, 0.95)
             for k in range(sides)]
    tip = p + d * length
    inside = p + d * length * 0.3
    for k in range(sides):
        j = (k + 1) % sides
        oface(body, (ring0[k], ring0[j], ring1[j], ring1[k]), inside)
        oface(tip_part, (ring1[k], ring1[j], tip), inside)


def ridged_tube(part, rng, pts, radii, sides=9, ridge=0.14, twist=0.0, tip=True):
    """Tube à rayon variable, section cannelée (écorce en relief), vrille optionnelle."""
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    base_f = [1 + ridge * (1.0 if k % 2 == 0 else -0.6) * rng.uniform(0.7, 1.25) for k in range(sides)]
    rings = []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        other = t.cross(side)
        ring = []
        for k in range(sides):
            a = k / sides * TAU + twist * i
            f = base_f[k] * (1 + rng.uniform(-0.05, 0.05) * (ridge > 0))
            ring.append(part.v(pts[i] + (side * math.cos(a) + other * math.sin(a)) * max(radii[i], 0.02) * f))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            part.face((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if tip:
        top = part.v(pts[-1] + tans[-1] * max(radii[-1], 0.05) * 0.8)
        for k in range(sides):
            part.face((rings[-1][k], rings[-1][(k + 1) % sides], top))


def scute(part, c, rad, tan, r, w, h, k):
    """Écaille d'écorce en relief (toit à 2 pans) posée sur le tronc au point d'axe c."""
    u = tan.cross(rad).normalized()
    base = [c + rad * r * 0.97 + u * sx * w + tan * sy * h for sx in (-1, 1) for sy in (-1, 1)]
    rg = [c + rad * r * (1 + k) + tan * sy * h * 0.55 for sy in (-1, 1)]
    inside = c + rad * r * 0.6
    # base : (-u,-t) (-u,+t) (+u,-t) (+u,+t)
    oface(part, (base[0], base[1], rg[1], rg[0]), inside)
    oface(part, (base[2], base[3], rg[1], rg[0]), inside)
    oface(part, (base[0], base[2], rg[0]), inside)
    oface(part, (base[1], base[3], rg[1]), inside)


# ----------------------------------------------------------------------------------------------
# Contexte de génération
# ----------------------------------------------------------------------------------------------


class Gen:
    """Contient les pièces d'un arbre et trois flux aléatoires indépendants (squelette, feuillage, détails),
    de sorte que le LOD garde exactement le même squelette que le modèle plein."""

    def __init__(self, name, spec, q=1.0):
        self.name, self.spec, self.q = name, spec, q
        self.rs = random.Random(f"{name}-sk")
        self.rf = random.Random(f"{name}-fo-{q}")
        self.rd = random.Random(f"{name}-dt-{q}")
        self.sz = 1.0 if q >= 1 else 1.5
        mk = lambda n, k, d: T.Part(n, tuple(spec.get(k, d)))  # noqa: E731
        self.parts = {
            "Trunk": mk("Trunk", "trunk", (90, 66, 50)),
            "Foliage_A": mk("Foliage_A", "a", (30, 70, 50)),
            "Foliage_B": mk("Foliage_B", "b", (70, 120, 80)),
            "Accent": mk("Accent", "accent", (240, 246, 252)),
            "Glow": mk("Glow", "glow", (110, 200, 255)),
        }

    def n(self, x, mn=1):
        return max(mn, round(x * self.q))

    def sides(self, s):
        return s if self.q >= 1 else max(3, s // 2)

    def tris(self):
        return {k: p.tris() for k, p in self.parts.items() if not p.empty()}


def trunk_curve(G, H, R, lean, wig, n=9, taper=0.35):
    rs = G.rs
    a = rs.uniform(0, TAU)
    d0 = Vector((math.cos(a) * lean, math.sin(a) * lean, 1))
    return T.grow(rs, (0, 0, -0.6), d0, H + 0.6, R, R * taper, n, 0.03, wig)


def build_trunk(G, pts, radii, sides, ridge, flare=1.0, twist=0.0, plates=0, tip=True, trange=(0.05, 0.7), part=None):
    n = len(radii)
    mult = [1 + flare, 1 + flare * 0.35, 1 + flare * 0.08] + [1] * max(0, n - 3)
    rr = [r * m for r, m in zip(radii, mult)]
    part = part or G.parts["Trunk"]
    ridged_tube(part, G.rd, pts, rr, G.sides(sides), ridge if G.q >= 1 else 0.0, twist, tip)
    for _ in range(G.n(plates, 0)):
        t = G.rd.uniform(*trange)
        p, tan, r = T.sample(pts, rr, t)
        rad = T.rot_about(tan.orthogonal().normalized(), tan, G.rd.uniform(0, TAU))
        scute(part, p, rad, tan, r, r * G.rd.uniform(0.2, 0.34), G.rd.uniform(0.5, 1.1), G.rd.uniform(0.1, 0.2))


def roots(G, R, count, rmul=0.5, reach=(1.2, 2.0), zs=(1.0, 1.8), z_extra=0.0):
    """Racines apparentes en arcs qui plongent dans le sol, avec radicelles."""
    rs, tr = G.rs, G.parts["Trunk"]
    a0 = rs.uniform(0, TAU)
    sd = G.sides(5)
    for k in range(count):
        a = a0 + k * TAU / count + rs.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        far = R * rs.uniform(*reach)
        z0 = R * rs.uniform(*zs) + z_extra
        pts = [d * R * 0.3 + Vector((0, 0, z0)), d * (R + far * 0.35) + Vector((0, 0, z0 * 0.55)),
               d * (R + far * 0.7) + Vector((0, 0, z0 * 0.14)), d * (R + far) + Vector((0, 0, -0.5))]
        T.tube(tr, pts, [R * rmul, R * rmul * 0.7, R * rmul * 0.38, R * rmul * 0.12], sd)
        if rs.random() < 0.6:
            a2 = a + rs.choice((-1, 1)) * 0.5
            d2 = Vector((math.cos(a2), math.sin(a2), 0))
            p0 = pts[1]
            T.tube(tr, [p0, p0 + d2 * far * 0.4 + Vector((0, 0, -0.15)), p0 + d2 * far * 0.75 + Vector((0, 0, -0.5))],
                   [R * rmul * 0.35, R * rmul * 0.2, R * rmul * 0.06], 3)


def stubs(G, pts, radii, n, trange, length=(1.2, 2.4)):
    """Chicots : bases de branches mortes cassées sur le tronc nu."""
    rs, tr = G.rs, G.parts["Trunk"]
    for _ in range(n):
        t = rs.uniform(*trange)
        p, tan, r = T.sample(pts, radii, t)
        a = rs.uniform(0, TAU)
        d = Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, rs.uniform(0.1, 0.5))).normalized()
        L = rs.uniform(*length)
        sp, sr = T.grow(rs, p, d, L, max(r * 0.28, 0.14), 0.07, 2, 0.03, 0.08)
        T.tube(tr, sp, sr, G.sides(4))


# ----------------------------------------------------------------------------------------------
# Feuillage : masses d'aiguilles, ramures, neige
# ----------------------------------------------------------------------------------------------


def mass(G, c, rx, ry, rz, n, length, w, up=0.3, lower=0.3, core=True):
    """Masse dense d'aiguilles : noyau bosselé + pointes radiales (bord déchiqueté). Dessus clair (B), dessous sombre (A)."""
    A, B, rf = G.parts["Foliage_A"], G.parts["Foliage_B"], G.rf
    if core:
        T.lobe_core(A, rf, c, rx * 0.74, ry * 0.74, rz * 0.74)
    s = G.sz
    for _ in range(G.n(n, 6)):
        d = Vector((rf.gauss(0, 1), rf.gauss(0, 1), rf.gauss(0, 1))).normalized()
        if d.z < 0 and rf.random() > lower:
            d.z = -d.z * 0.4
        nrm = Vector((d.x / rx, d.y / ry, d.z / rz)).normalized()
        p = c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 0.9
        sd = (nrm + Z * up).normalized()
        part = B if nrm.z + rf.uniform(-0.2, 0.2) > 0.1 else A
        spike(part, rf, p, sd, length * s * rf.uniform(0.75, 1.3), w * s * rf.uniform(0.8, 1.2))
    return (c, rx, ry, rz)


def spray(G, pts, w0, w1, rows=2, zt=(0.38, 0.32), tipw=1.2):
    """Ramure d'aiguilles le long d'une polyligne : deux rangées de pointes de chaque côté (dessous A, dessus B)."""
    A, B, rf = G.parts["Foliage_A"], G.parts["Foliage_B"], G.rf
    m = len(pts) - 1
    s = G.sz
    f = Vector((1, 0, 0))
    sp = 1.0
    for i in range(1, m + 1):
        t = i / m
        q = pts[i]
        f = (pts[min(i + 1, m)] - pts[i - 1]).normalized()
        side = f.cross(Z)
        side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
        w = (w0 + (w1 - w0) * t) * s
        sp = (pts[i] - pts[i - 1]).length
        for sg in (-1, 1):
            for r in range(rows):
                k = 1.0 if r == 0 else 0.58
                off = f * (-sp * 0.5 * r)
                d = (side * sg * 0.85 + f * 0.35 - Z * zt[0]).normalized()
                spike(A, rf, q + off - Z * 0.12, d, w * k * rf.uniform(0.9, 1.15), sp * 0.6 * s)
                d = (side * sg * 0.85 + f * 0.4 + Z * zt[1]).normalized()
                spike(B, rf, q + off + Z * 0.08, d, w * k * rf.uniform(0.9, 1.15), sp * 0.6 * s)
        spike(B, rf, q + Z * 0.12, Z * 0.8 + f * 0.5, w * 0.42, sp * 0.55 * s)
    spike(A, rf, pts[-1], f, max(w1, 0.8) * tipw * s, sp * 0.5 * s)


def snow_ribbon(G, pts, w0, w1):
    """Neige posée sur une ramure : bourrelet à bord dentelé (pièce Accent)."""
    acc = G.parts["Accent"]
    m = len(pts) - 1
    rows = []
    f = Vector((1, 0, 0))
    for i in range(1, m + 1):
        t = i / m
        q = pts[i] + Z * 0.5
        f = (pts[min(i + 1, m)] - pts[i - 1]).normalized()
        side = f.cross(Z)
        side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
        w = (w0 + (w1 - w0) * t) * 0.5 * (1.0 if i % 2 == 0 else 0.68)
        rows.append((q - side * w - Z * 0.5, q + Z * 0.22, q + side * w - Z * 0.5))
    for a, b in zip(rows, rows[1:]):
        inside = (a[1] + b[1]) / 2 - Z * 0.9
        oface(acc, (a[0], b[0], b[1], a[1]), inside)
        oface(acc, (a[1], b[1], b[2], a[2]), inside)
    r = rows[-1]
    tip = pts[-1] + f * 0.7 + Z * 0.05
    inside = r[1] - Z * 0.9
    oface(acc, (r[0], r[1], tip), inside)
    oface(acc, (r[1], r[2], tip), inside)


def core_skirt(G, c, Rr, h, droop, lobes):
    """Jupe festonnée pleine (noyau d'un étage de conifère) : comble le centre sous les ramures."""
    A, rf = G.parts["Foliage_A"], G.rf
    N = lobes * 2
    off = rf.uniform(0, TAU)
    ring = []
    for k in range(N):
        ph = off + k / N * TAU
        if k % 2 == 0:
            rr, dz = Rr * rf.uniform(0.9, 1.1), -droop * rf.uniform(0.8, 1.2)
        else:
            rr, dz = Rr * rf.uniform(0.5, 0.65), droop * 0.1
        ring.append(c + Vector((math.cos(ph) * rr, math.sin(ph) * rr, dz)))
    ins = c + Z * h * 0.25
    for k in range(N):
        j = (k + 1) % N
        oface(A, (c + Z * h, ring[k], ring[j]), ins)
        oface(A, (c + Z * h * 0.05, ring[j], ring[k]), ins)


def cones(G, anchors, n, size=(0.8, 1.2), w=0.36):
    """Cônes (pointes pendantes) sous les masses, pièce Accent."""
    acc, rd = G.parts["Accent"], G.rd
    for _ in range(G.n(n, 0)):
        c, rx, ry, rz = rd.choice(anchors)
        p = c + Vector((rd.uniform(-0.65, 0.65) * rx, rd.uniform(-0.65, 0.65) * ry, -rz * 0.6))
        spike(acc, rd, p, Vector((rd.uniform(-0.3, 0.3), rd.uniform(-0.3, 0.3), -1)), rd.uniform(*size), w)


def limb(G, pos, d, L, r0, trop=0.06, wig=0.1, nseg=4, tipr=0.12):
    bp, br = T.grow(G.rs, pos, d, L, r0, tipr, nseg, trop, wig)
    T.tube(G.parts["Trunk"], bp, br, G.sides(5))
    return bp, br


def dirv(az, el):
    return Vector((math.sin(el) * math.cos(az), math.sin(el) * math.sin(az), math.cos(el)))


# ----------------------------------------------------------------------------------------------
# Espèces
# ----------------------------------------------------------------------------------------------


def build_pin_noir(G, var):
    """Pin noir : fût sombre profondément cannelé, nu sur la moitié basse, houppier en plateaux plats de longues aiguilles.
    Variante 3 : tronc cassé en éclats, cime tombée couchée au sol."""
    s, rs, tr, rd = G.spec, G.rs, G.parts["Trunk"], G.rd
    H, R, reach = rs.uniform(*s["H"]), rs.uniform(*s["R"]), rs.uniform(*s["reach"])
    broken = var == 3
    Hc = H * (0.7 if broken else 1.0)
    pts, radii = trunk_curve(G, Hc, R, 0.3 if var == 2 else 0.07, 0.05, taper=0.62 if broken else 0.42)
    build_trunk(G, pts, radii, 10, 0.2, flare=1.3, plates=80)
    roots(G, R, 6, 0.55)
    stubs(G, pts, radii, 6, (0.12, 0.5))
    start, nb = (0.3, 4) if broken else (0.5, 9)
    az = rs.uniform(0, TAU)
    pads = []
    for k in range(nb):
        tn = (k + rs.uniform(0, 0.6)) / nb
        t = start + ((0.66 if broken else 0.97) - start) * tn
        pos, tan, rad = T.sample(pts, radii, t)
        az += 2.4 + rs.uniform(-0.5, 0.5)
        el = math.radians(86 - 34 * tn + rs.uniform(-6, 6))
        d = dirv(az, el)
        L = reach * (1.0 - 0.62 * tn) * rs.uniform(0.85, 1.1)
        bp, br = limb(G, pos, d, L, max(rad * 0.5, 0.22), 0.07, 0.08)
        pr = 3.0 + 2.9 * (L / reach)
        dead = broken and k == 0
        if not dead:
            pads.append(mass(G, bp[-1] + Z * pr * 0.1, pr, pr * 0.95, pr * 0.34, 170, pr * 0.5, pr * 0.085, up=0.35))
            if rs.random() < 0.85:
                p2, t2, r2 = T.sample(bp, br, 0.55)
                pads.append(mass(G, p2 + Z * pr * 0.1, pr * 0.66, pr * 0.62, pr * 0.24, 80, pr * 0.36, pr * 0.07, up=0.35))
            p3, t3, r3 = T.sample(bp, br, 0.45)
            ax = T.rot_about(t3.orthogonal().normalized(), t3, rs.uniform(0, TAU))
            d3 = (T.rot_about(t3, ax, math.radians(rs.uniform(35, 60))) + Z * 0.25).normalized()
            sb, sr = T.grow(rs, p3, d3, L * 0.45, r3 * 0.6, 0.1, 3, 0.07, 0.1)
            T.tube(tr, sb, sr, G.sides(4))
            pads.append(mass(G, sb[-1] + Z * 0.3, pr * 0.6, pr * 0.6, pr * 0.22, 60, pr * 0.34, pr * 0.07, up=0.35))
        else:  # branche morte, brisée
            T.tube(tr, [bp[-1], bp[-1] + d * 1.2 + Z * 0.5], [0.12, 0.04], 3)
    if not broken:
        top = pts[-1]
        pads.append(mass(G, top + Z * 1.0, 3.6, 3.6, 2.2, 150, 1.9, 0.32, up=0.6))
    else:
        top = pts[-1]
        for k in range(7):  # éclats de la cassure
            a = k * TAU / 7 + rs.uniform(-0.2, 0.2)
            p = top + Vector((math.cos(a), math.sin(a), 0)) * R * 0.3 + Vector((0, 0, -0.8))
            spike(tr, rs, p, Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1)), rs.uniform(2.5, 8.0), R * rs.uniform(0.22, 0.36))
        # cime tombée, couchée au sol, encore garnie
        a = rs.uniform(0, TAU)
        dh = Vector((math.cos(a), math.sin(a), 0))
        base = dh * (R * 2.0 + 3.5) + Vector((0, 0, 0.8))
        lp, lr = T.grow(rs, base, dh + Z * 0.12, H * 0.34, R * 0.55, R * 0.12, 6, -0.05, 0.05)
        lp = [Vector((p.x, p.y, max(p.z, 0.35 + 0.5 * (1 - i / len(lp))))) for i, p in enumerate(lp)]
        ridged_tube(tr, rd, lp, lr, G.sides(8), 0.18 if G.q >= 1 else 0, 0.0, True)
        for i in (2, 3, 4):
            sp, sr = T.grow(rs, lp[i], Vector((rs.uniform(-1, 1), rs.uniform(-1, 1), 0.7)), 2.4, 0.22, 0.06, 2, 0.05, 0.1)
            T.tube(tr, sp, sr, G.sides(4))
            pads.append(mass(G, sp[-1] + Z * 0.2, 1.6, 1.6, 0.8, 35, 0.8, 0.28, up=0.35))
        pads.append(mass(G, lp[-1] + Z * 0.5, 2.0, 2.0, 1.0, 45, 1.0, 0.32, up=0.35))
    cones(G, pads, 14)


def build_if(G, var):
    """If millénaire : tronc massif formé de fûts cannelés soudés, dôme dense et bas de ramures retombantes, baies rouges."""
    s, rs, tr = G.spec, G.rs, G.parts["Trunk"]
    R = rs.uniform(*s["R"])
    nst = (4, 5, 6)[var - 1]
    core_pts, core_r = T.grow(rs, (0, 0, -0.6), Vector((0, 0, 1)), 5.8, R * 0.9, R * 0.8, 3, 0.0, 0.02)
    build_trunk(G, core_pts, core_r, 12, 0.24, flare=0.8, plates=40, tip=False, trange=(0.05, 0.9))
    roots(G, R, 7, 0.6, (1.3, 2.2), (0.9, 1.5))
    a0 = rs.uniform(0, TAU)
    anchors = []
    heads = []
    for k in range(nst):
        a = a0 + k * TAU / nst + rs.uniform(-0.25, 0.25)
        base = Vector((math.cos(a), math.sin(a), 0)) * R * 0.55 + Vector((0, 0, 0.6))
        d = Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 1))
        Ls = rs.uniform(7.6, 9.0)
        sp, sr = T.grow(rs, base, d, Ls, R * 0.6, R * 0.34, 5, 0.04, 0.05)
        ridged_tube(tr, G.rd, sp, sr, G.sides(8), 0.3 if G.q >= 1 else 0, 0.22, True)
        heads.append((sp, sr, a))
    for sp, sr, a in heads:
        for _ in range(2):  # grosses charpentières vers l'extérieur
            pos, tan, rad = T.sample(sp, sr, rs.uniform(0.6, 0.95))
            az = a + rs.uniform(-0.8, 0.8)
            d = dirv(az, math.radians(rs.uniform(45, 70)))
            bp, br = limb(G, pos, d, rs.uniform(4.0, 5.5), rad * 0.55, 0.05, 0.1)
            rr = rs.uniform(3.6, 4.6)
            anchors.append(mass(G, bp[-1] + Z * 2.4, rr, rr, rr * 0.72, 150, rr * 0.4, rr * 0.085, up=0.2))
        # branche basse retombante
        pos, tan, rad = T.sample(sp, sr, 0.62)
        az = a + rs.uniform(-0.4, 0.4)
        bp, br = limb(G, pos, dirv(az, math.radians(76)), rs.uniform(4.5, 5.5), rad * 0.5, -0.03, 0.08)
        rr = rs.uniform(3.0, 3.6)
        anchors.append(mass(G, bp[-1] + Vector((0, 0, 1.6)), rr, rr, rr * 0.62, 120, rr * 0.4, rr * 0.085, up=0.1, lower=0.6))
    anchors.append(mass(G, Vector((0, 0, 13.0)), 5.4, 5.4, 3.8, 200, 2.2, 0.45, up=0.4))
    anchors.append(mass(G, Vector((0, 0, 9.6)), 5.0, 5.0, 2.2, 130, 1.8, 0.4, up=0.2, lower=0.5))
    # baies rouges (arilles)
    acc, rd = G.parts["Accent"], G.rd
    for _ in range(G.n(44, 0)):
        c, rx, ry, rz = rd.choice(anchors)
        d = Vector((rd.gauss(0, 1), rd.gauss(0, 1), rd.gauss(0, 0.7))).normalized()
        T.tetra(acc, c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 0.97, 0.22, rd)


def build_cedre(G, var):
    """Cèdre étagé : fût droit, 6 à 7 étages de plateaux horizontaux qui rétrécissent vers la cime (silhouette de pagode)."""
    s, rs, tr = G.spec, G.rs, G.parts["Trunk"]
    H, R, reach = rs.uniform(*s["H"]), rs.uniform(*s["R"]), rs.uniform(*s["reach"])
    pts, radii = trunk_curve(G, H, R, 0.04 + 0.05 * (var == 3), 0.03, taper=0.28)
    build_trunk(G, pts, radii, 10, 0.16, flare=1.2, plates=60, trange=(0.05, 0.3))
    roots(G, R, 6, 0.5)
    stubs(G, pts, radii, 4, (0.1, 0.26))
    tiers = (5, 6, 5)[var - 1]
    az = rs.uniform(0, TAU)
    anchors = []
    for ti in range(tiers):
        tn = ti / (tiers - 1)
        t = 0.34 + 0.56 * tn
        nb = round(6 - 2 * tn)
        Lb = reach * (1 - 0.74 * tn ** 1.15)
        pos, tan, rad = T.sample(pts, radii, t)
        az += rs.uniform(0.5, 1.0)
        for k in range(nb):
            a = az + k * TAU / nb + rs.uniform(-0.2, 0.2)
            L = Lb * rs.uniform(0.85, 1.1)
            h = Vector((math.cos(a), math.sin(a), 0))
            m = 5
            bp = [pos + h * (L * i / m) + Z * (-L * 0.04 * (i / m) + L * 0.16 * (i / m) ** 3 + rs.uniform(-0.1, 0.1)) for i in range(m + 1)]
            br = [max(rad * 0.5 * (1 - i / m), 0.1) + 0.1 for i in range(m + 1)]
            if G.q < 1 and k % 2:
                continue
            T.tube(tr, bp, br, G.sides(5))
            w0, w1 = 0.19 * L + 0.9, 0.08 * L + 0.5
            spray(G, bp, w0, w1, rows=2 if G.q >= 1 else 1, zt=(0.1, 0.16), tipw=1.0)
            anchors.append(mass(G, bp[3] + Z * 0.1, w0 * 0.9, w0 * 0.9, w0 * 0.2, 36, w0 * 0.5, w0 * 0.1, up=0.1, lower=0.1))
        anchors.append(mass(G, pos + Z * 0.2, Lb * 0.26 + 0.8, Lb * 0.26 + 0.8, 0.7, 40, 1.0, 0.22, up=0.1, lower=0.2))
    top = pts[-1]
    anchors.append(mass(G, top + Z * 1.3, 1.7, 1.7, 2.6, 50, 1.2, 0.4, up=0.7))
    cones(G, anchors, 8, (0.9, 1.4), 0.42)


def build_cembro(G, var):
    """Pin cembro tordu : tronc vrillé et couché par le vent, charpentières tourmentées côté sous le vent, houppets d'aiguilles
    en pompons. Variante 2 : deux troncs. Variante 3 : arbre couché (krummholz), tronc rampant."""
    s, rs, tr = G.spec, G.rs, G.parts["Trunk"]
    H, R = rs.uniform(*s["H"]), rs.uniform(*s["R"])
    wind = rs.uniform(0, TAU)
    anchors = []

    def stem(pts, radii, nb, t0, upright):
        for k in range(nb):
            tn = (k + rs.uniform(0, 0.7)) / nb
            t = t0 + (0.96 - t0) * tn
            pos, tan, rad = T.sample(pts, radii, t)
            if upright:
                az = rs.uniform(0, TAU)
                d = dirv(az, math.radians(rs.uniform(18, 55)))
            else:
                az = wind + rs.uniform(-1.25, 1.25) if rs.random() < 0.8 else wind + math.pi + rs.uniform(-0.4, 0.4)
                d = dirv(az, math.radians(rs.uniform(52, 82)))
            L = (3.0 + 4.0 * (1 - 0.5 * tn)) * rs.uniform(0.85, 1.15) * (H / 11)
            bp, br = limb(G, pos, d, L, max(rad * 0.5, 0.24), 0.12, 0.22)
            if (not upright) and abs((az - wind + math.pi) % TAU - math.pi) > 1.6 and rs.random() < 0.7:
                T.tube(tr, [bp[-1], bp[-1] + d * 1.6 + Z * 0.4], [0.12, 0.04], 3)  # branche morte côté au vent
                continue
            rr = rs.uniform(2.2, 3.0) * (0.85 + 0.3 * (1 - tn))
            anchors.append(mass(G, bp[-1] + Z * rr * 0.2, rr, rr, rr * 0.75, 130, rr * 0.55, rr * 0.1, up=0.3, lower=0.5))
            if rs.random() < 0.5:
                p2, t2, r2 = T.sample(bp, br, 0.5)
                anchors.append(mass(G, p2 + Z * 0.5, rr * 0.6, rr * 0.6, rr * 0.45, 45, rr * 0.34, rr * 0.13, up=0.3, lower=0.5))

    if var == 3:
        # tronc rampant : part à l'horizontale, se redresse en bout
        d0 = Vector((math.cos(wind), math.sin(wind), 0.28))
        pts, radii = T.grow(rs, (0, 0, -0.5), d0, 13.0, R * 1.15, R * 0.45, 9, 0.045, 0.16)
        pts = [Vector((p.x, p.y, max(p.z, 0.6 + 0.3 * math.sin(i)))) if i else p for i, p in enumerate(pts)]
        build_trunk(G, pts, radii, 10, 0.26, flare=1.1, twist=0.3, plates=60, trange=(0.05, 0.9))
        roots(G, R * 1.1, 7, 0.6, (1.4, 2.4), (0.8, 1.4))
        stem(pts, radii, 7, 0.18, True)
        end = pts[-1]
        anchors.append(mass(G, end + Z * 1.2, 3.2, 3.2, 2.4, 110, 1.7, 0.5, up=0.4, lower=0.5))
    else:
        lean = 0.5 if var == 1 else 0.38
        d0 = Vector((math.cos(wind) * lean, math.sin(wind) * lean, 1))
        if var == 2:
            fh = 0.34
            pts, radii = T.grow(rs, (0, 0, -0.6), d0, H * fh + 0.6, R, R * 0.85, 4, 0.04, 0.08)
            build_trunk(G, pts, radii, 10, 0.26, flare=1.1, twist=0.3, plates=40, tip=False, trange=(0.05, 0.9))
            base = pts[-1]
            for k, az2 in enumerate((wind - 0.7, wind + 0.9)):
                dd = dirv(az2, math.radians(30 + 8 * k))
                sp, sr = T.grow(rs, base, dd, H * 0.78, R * 0.72, R * 0.2, 7, 0.06, 0.15)
                ridged_tube(tr, G.rd, sp, sr, G.sides(9), 0.26 if G.q >= 1 else 0, 0.3, True)
                stem(sp, sr, 5, 0.3, False)
                anchors.append(mass(G, sp[-1] + Z * 1.2, 3.0, 3.0, 2.4, 100, 1.7, 0.5, up=0.4, lower=0.5))
        else:
            pts, radii = T.grow(rs, (0, 0, -0.6), d0, H + 0.6, R, R * 0.3, 9, 0.04, 0.14)
            build_trunk(G, pts, radii, 10, 0.26, flare=1.2, twist=0.34, plates=70)
            stem(pts, radii, 7, 0.28, False)
            anchors.append(mass(G, pts[-1] + Z * 1.4, 3.4, 3.4, 2.6, 110, 1.8, 0.55, up=0.4, lower=0.5))
        roots(G, R, 6, 0.55, (1.2, 2.2), (0.9, 1.6))
        stubs(G, pts, radii, 3, (0.1, 0.4), (1.0, 2.0))
    cones(G, anchors, 8, (0.7, 1.0), 0.34)


def build_sapin_givre(G, var):
    """Sapin du givre : cône étroit de ramures retombantes (dessous sombre, dessus clair) chargées de neige (Accent)."""
    s, rs, tr = G.spec, G.rs, G.parts["Trunk"]
    H, R, rb = rs.uniform(*s["H"]), rs.uniform(*s["R"]), rs.uniform(*s["rbase"])
    pts, radii = trunk_curve(G, H, R, 0.04 + 0.03 * (var == 3), 0.025, n=7, taper=0.15)
    build_trunk(G, pts, radii, 9, 0.15, flare=1.1, plates=40, trange=(0.03, 0.2))
    roots(G, R, 5, 0.5)
    tiers = (13, 14, 14)[var - 1]
    z0 = H * 0.16
    spacing = (H * 0.95 - z0) / (tiers - 1)
    az = rs.uniform(0, TAU)
    drp = (1.0, 1.4, 0.8)[var - 1]
    for ti in range(tiers):
        tn = ti / (tiers - 1)
        z = z0 + spacing * ti
        p, _, rad = T.sample(pts, radii, (z + 0.6) / (H + 0.6))
        Lb = rb * (1 - tn) ** 0.85 + 0.9
        nb = max(4, round(7.5 - 3.2 * tn))
        az += rs.uniform(0.4, 0.9)
        core_skirt(G, Vector((p.x, p.y, z)), Lb * 0.5, spacing * 1.8, drp * 0.9 * (0.5 + 0.5 * (1 - tn)), 9)
        for k in range(nb):
            a = az + k * TAU / nb + rs.uniform(-0.25, 0.25)
            h = Vector((math.cos(a), math.sin(a), 0))
            L = Lb * rs.uniform(0.88, 1.08)
            m = 4
            bp = [Vector((p.x, p.y, z)) + h * (L * i / m) + Z * (-drp * L * 0.3 * (i / m) * (1 - 0.45 * i / m) + 0.5 * (i / m) ** 3 + rs.uniform(-0.1, 0.1)) for i in range(m + 1)]
            br = [max(rad * 0.45 * (1 - i / m), 0.08) + 0.08 for i in range(m + 1)]
            if G.q < 1 and k % 2:
                continue
            T.tube(tr, bp, br, G.sides(4))
            bq = bp if G.q >= 1 else [bp[0], bp[2], bp[4]]
            w0, w1 = 0.36 * L + 0.5, 0.12 * L + 0.4
            spray(G, bq, w0, w1, rows=2, zt=(0.45, 0.3), tipw=1.1)
            if rs.random() < 0.85:
                snow_ribbon(G, bq, w0, w1)
    top = pts[-1]
    A, acc, rf = G.parts["Foliage_A"], G.parts["Accent"], G.rf
    for _ in range(G.n(8)):  # flèche sommitale en pointes
        spike(A, rf, top + Vector((rf.gauss(0, 0.2), rf.gauss(0, 0.2), -2.4 + rf.uniform(0, 1.2))), Vector((rf.gauss(0, 0.25), rf.gauss(0, 0.25), 1)), rf.uniform(2.2, 4.4), 0.55)
    for k in range(5):  # calotte de neige sur la cime
        a = k * TAU / 5
        spike(acc, rf, top + Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, -1.2)), Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, 1)), 2.0, 0.55)


def build_cristal(G, var):
    """Arbre de givre cristallin : fût pâle, branches anguleuses en candélabre, grappes de cristaux prismatiques (A fût, B pointe),
    givre pendant (Accent), quelques cristaux lumineux bleutés discrets (Glow)."""
    s, rs, tr, rd = G.spec, G.rs, G.parts["Trunk"], G.rd
    A, B, acc, glow = G.parts["Foliage_A"], G.parts["Foliage_B"], G.parts["Accent"], G.parts["Glow"]
    H, R, reach = rs.uniform(*s["H"]), rs.uniform(*s["R"]), rs.uniform(*s["reach"])
    pts, radii = trunk_curve(G, H, R, (0.16, 0.08, 0.3)[var - 1], 0.09, n=7, taper=0.3)
    build_trunk(G, pts, radii, 7, 0.14, flare=1.2, plates=24)
    roots(G, R, 5, 0.5)
    nb = (9, 8, 9)[var - 1]
    az = rs.uniform(0, TAU)
    tips = []
    for k in range(nb):
        tn = (k + rs.uniform(0, 0.6)) / nb
        t = 0.34 + 0.6 * tn
        pos, tan, rad = T.sample(pts, radii, t)
        az += 2.4 + rs.uniform(-0.4, 0.4)
        d = dirv(az, math.radians(66 - 36 * tn + rs.uniform(-6, 6)))
        L = reach * (1 - 0.45 * tn) * rs.uniform(0.85, 1.12)
        bp, br = T.grow(rs, pos, d, L, max(rad * 0.5, 0.2), 0.1, 3, 0.1, 0.3)
        T.tube(tr, bp, br, G.sides(4))
        tips.append((bp[-1], d, 1.0))
        for _ in range(2):
            p2, t2, r2 = T.sample(bp, br, rs.uniform(0.45, 0.85))
            ax = T.rot_about(t2.orthogonal().normalized(), t2, rs.uniform(0, TAU))
            d2 = (T.rot_about(t2, ax, math.radians(rs.uniform(35, 60))) + Z * 0.3).normalized()
            sp, sr = T.grow(rs, p2, d2, L * 0.5, r2 * 0.6, 0.08, 2, 0.1, 0.25)
            T.tube(tr, sp, sr, G.sides(3))
            tips.append((sp[-1], d2, 0.75))
    tips.append((pts[-1], Z, 1.5))
    glow_budget = G.n(8, 3)
    for i, (c, d0, sc) in enumerate(tips):
        if G.q < 1 and sc < 1 and i % 2:
            continue
        nn = G.n(9 if sc >= 1 else 6, 3)
        for j in range(nn):
            ax = T.rot_about(d0.orthogonal().normalized(), d0, rd.uniform(0, TAU))
            dd = T.rot_about(d0, ax, math.radians(rd.uniform(0, 48) if j else 0))
            Lc = rd.uniform(2.4, 4.8) * sc * (1.6 if j == 0 and sc >= 1.5 else 1.0) * G.sz
            crystal(A, B, rd, c + dd * 0.2, dd, Lc, (0.38 + 0.1 * Lc) * (1.2 if G.q < 1 else 1.0), 6 if G.q >= 1 else 4)
        for _ in range(G.n(2, 0)):  # givre pendant
            spike(acc, rd, c + Vector((rd.gauss(0, 0.5), rd.gauss(0, 0.5), -0.2)), Vector((rd.uniform(-0.2, 0.2), rd.uniform(-0.2, 0.2), -1)), rd.uniform(1.0, 2.0) * G.sz, 0.22)
        if glow_budget > 0 and i % 4 == 1:
            glow_budget -= 1
            crystal(glow, glow, rd, c + d0 * 0.5, d0 + Vector((rd.uniform(-0.3, 0.3), rd.uniform(-0.3, 0.3), 0)), rd.uniform(1.0, 1.6), 0.26, 4)
    for k in range(G.n(7, 3)):  # éclats de glace au pied
        a = k * TAU / 7 + rd.uniform(-0.3, 0.3)
        r = R * rd.uniform(1.9, 3.2)
        crystal(A, B, rd, Vector((math.cos(a) * r, math.sin(a) * r, -0.3)), Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1)), rd.uniform(1.2, 2.6) * G.sz, 0.3, 5)


# ----------------------------------------------------------------------------------------------
# Catalogue
# ----------------------------------------------------------------------------------------------

SPECIES = {
    "pin_noir": dict(builder=build_pin_noir, var=3, H=(24, 30), R=(1.25, 1.55), reach=(9.0, 11.0),
                     trunk=(66, 54, 48), a=(20, 58, 44), b=(62, 108, 62), accent=(124, 84, 52),
                     biomes=["taiga", "foret_coniferes", "hauts_pics_enneiges"],
                     notes="fût sombre cannelé nu sur la moitié basse, plateaux plats de longues aiguilles ; variante 03 : tronc cassé en éclats et cime tombée au sol ; cônes en Accent"),
    "if_millenaire": dict(builder=build_if, var=3, R=(2.6, 3.1), trunk=(108, 58, 46), a=(18, 52, 40), b=(48, 94, 58), accent=(204, 44, 44),
                          biomes=["foret_coniferes", "taiga", "lacs_altitude"],
                          notes="tronc massif de 4 à 6 fûts cannelés soudés, dôme dense, grosses racines ; baies rouges en Accent"),
    "cedre_etage": dict(builder=build_cedre, var=3, H=(22, 28), R=(1.5, 1.9), reach=(10.5, 12.5),
                        trunk=(112, 80, 60), a=(34, 84, 82), b=(92, 148, 138), accent=(130, 96, 66),
                        biomes=["foret_coniferes", "taiga", "fjords"],
                        notes="6-7 étages de plateaux horizontaux, silhouette de pagode ; cônes en Accent"),
    "pin_cembro": dict(builder=build_cembro, var=3, H=(9, 13), R=(1.3, 1.6), trunk=(120, 84, 62), a=(46, 84, 74), b=(106, 146, 112), accent=(104, 66, 84),
                       biomes=["hauts_pics_enneiges", "toundra", "lacs_altitude"],
                       notes="tronc vrillé penché par le vent, houppets en pompons côté sous le vent ; variante 02 à deux troncs, variante 03 couchée (krummholz) ; cônes en Accent"),
    "sapin_givre": dict(builder=build_sapin_givre, var=3, H=(26, 33), R=(1.2, 1.45), rbase=(7.0, 8.2),
                        trunk=(92, 66, 54), a=(22, 62, 52), b=(52, 112, 90), accent=(240, 246, 252),
                        biomes=["foret_givree", "taiga", "glacier", "hauts_pics_enneiges"],
                        notes="ramures retombantes chargées de neige ; Accent = neige (pièce claire, à ne pas teinter en vert)"),
    "givre_cristal": dict(builder=build_cristal, var=3, H=(17, 22), R=(1.2, 1.5), reach=(7.0, 8.5),
                                trunk=(176, 192, 208), a=(108, 164, 214), b=(206, 236, 252), accent=(238, 246, 254), glow=(110, 200, 255),
                                biomes=["foret_givree", "glacier"],
                                notes="branches anguleuses, grappes de cristaux prismatiques, givre pendant (Accent), cristaux lumineux bleutés (Glow, futur Neon)"),
}


def build(sid, var, q=1.0):
    name = f"Arbre_{sid}_{var:02d}"
    G = Gen(name, SPECIES[sid], q)
    SPECIES[sid]["builder"](G, var)
    return G


def bbox(parts):
    pts = [v.co for p in parts.values() for v in p.bm.verts]
    xs, ys, zs = [q.x for q in pts], [q.y for q in pts], [q.z for q in pts]
    return {"largeur": max(xs) - min(xs), "profondeur": max(ys) - min(ys), "hauteur": max(zs), "pied": min(zs)}


def instantiate(parts, name):
    """Comme trees.instantiate, avec émission pour la pièce Glow."""
    root = T.instantiate(parts, name)
    for ch in root.children:
        if ch.name.startswith("Glow"):
            mat = ch.data.materials[0]
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            base = bsdf.inputs["Base Color"].default_value
            bsdf.inputs["Emission Color"].default_value = base
            bsdf.inputs["Emission Strength"].default_value = 3.0
    return root


def export(parts, name, path):
    T.reset()
    instantiate(parts, name)
    T.export_glb(path)


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = set(a[a.index("--only") + 1].split(",")) if "--only" in a else None
    no_render = "--no-render" in a
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(PREVIEW), exist_ok=True)
    t0 = time.time()
    models, jobs = [], []
    for sid, spec in SPECIES.items():
        if only and sid not in only:
            continue
        for var in range(1, spec["var"] + 1):
            name = f"Arbre_{sid}_{var:02d}"
            G = build(sid, var)
            tris = G.tris()
            total = sum(tris.values())
            assert total <= MODEL_BUDGET, f"{name} : {total} triangles"
            assert max(tris.values()) <= PART_BUDGET, f"{name} : pièce {tris}"
            box = bbox(G.parts)
            colors = {k: list(p.rgb) for k, p in G.parts.items() if not p.empty()}
            export(G.parts, name, os.path.join(OUT, name + ".glb"))
            L = build(sid, var, LOD_Q)
            ltris = L.tris()
            export(L.parts, name + "_LOD1", os.path.join(OUT, name + "_LOD1.glb"))
            models.append({
                "nom": name, "fichier": name + ".glb", "lod_fichier": name + "_LOD1.glb", "espece": sid, "variante": var,
                "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(ltris.values()), **ltris},
                "taille": [round(box["largeur"], 1), round(box["hauteur"], 1), round(box["profondeur"], 1)],
                "couleurs_defaut": colors, "biomes": spec["biomes"], "notes": spec["notes"],
            })
            jobs.append((sid, var))
            print(f"{name:30s} {total:6d} tris (LOD1 {sum(ltris.values()):5d})  h={box['hauteur']:5.1f} l={box['largeur']:5.1f}  {tris}", flush=True)
    if not models:
        print("aucun modèle")
        return
    path = os.path.join(OUT, "manifeste.json")
    old = []
    if only and os.path.exists(path):  # --only : on garde les autres espèces du manifeste
        with open(path, encoding="utf-8") as f:
            old = [m for m in json.load(f)["modeles"] if m["espece"] not in only]
    data = {
        "version": 1,
        "unite": "1 unité = 1 stud ; taille = [largeur X, hauteur Y, profondeur Z] en axes Roblox/GLB (Y haut) ; pied en (0,0,0)",
        "pieces": {"Trunk": "bois", "Foliage_A": "feuillage sombre / fût des cristaux", "Foliage_B": "feuillage clair / pointe des cristaux",
                   "Accent": "neige, baies, cônes, givre pendant", "Glow": "cristaux lumineux bleutés (futur Neon), givre_cristal seulement"},
        "modeles": sorted(old + models, key=lambda m: m["nom"]),
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    tm = [m["triangles"]["total"] for m in data["modeles"]]
    print(f"== {len(data['modeles'])} modèles, triangles max {max(tm)}  ({time.time() - t0:.0f} s)", flush=True)
    if no_render:
        return
    items = []
    maxvar = max(v for _, v in jobs)
    for var in range(1, maxvar + 1):  # une ligne par variante, une colonne par espèce
        for sid in SPECIES:
            if (sid, var) in jobs:
                items.append((build(sid, var).parts, f"{sid}_{var:02d}"))
    cols = len({s for s, _ in jobs})
    T.render_grid(PREVIEW, items, cols=cols, res=(1600, 900), samples=24)
    print("aperçu", PREVIEW, f"({time.time() - t0:.0f} s)")


if __name__ == "__main__":
    main()
