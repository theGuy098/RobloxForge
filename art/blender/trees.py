"""Arbres d'Orrevane : générateur procédural (Blender 5.3, bpy).

Usage :
    blender --background --python art/blender/trees.py
    blender --background --python art/blender/trees.py -- --only chene,sapin --no-render

Sortie : art/export/arbres/Arbre_<espece>_<NN>.glb, manifeste.json, apercus/<famille>.png.
La grammaire (paramètres) est décrite dans docs/arbres.md.

Chaque arbre est séparé en pièces nommées, sans texture, pour qu'un script Luau change Color3 par pièce :
    Trunk      bois (tronc, branches, racines)
    Foliage_A  feuillage de base (cœurs d'amas, dessous des cartes)
    Foliage_B  feuillage éclairé (dessus des cartes, étages de conifères)
    Accent     facultatif : fruits, fleurs, marques d'écorce, braises
1 unité Blender = 1 stud. Pied du tronc en (0, 0, 0), Z vers le haut.
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import reset, srgb_to_linear  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "export", "arbres")
PREVIEWS = os.path.join(OUT, "apercus")
MANIFEST = os.path.join(OUT, "manifeste.json")
TREE_BUDGET = 3000  # triangles par arbre (consigne de la tâche ; art_pipeline.md n'en fixe pas)
BUSH_BUDGET = 800
UP = Vector((0, 0, 1))
LOBE_K = 1.12  # échelle globale des amas de feuillage (réglage fin de la densité visuelle)

# ----------------------------------------------------------------------------------------------
# Outils géométriques
# ----------------------------------------------------------------------------------------------


def pick(rng, v):
    """Un tuple (a, b) est une plage tirée au hasard (entiers -> randint) ; sinon la valeur telle quelle."""
    if isinstance(v, tuple) and len(v) == 2:
        if isinstance(v[0], int) and isinstance(v[1], int):
            return rng.randint(v[0], v[1])
        return rng.uniform(v[0], v[1])
    return v


class Part:
    """Une pièce = un mesh = un matériau (nom identique)."""

    def __init__(self, name, rgb, smooth=False):
        self.name, self.rgb, self.smooth = name, rgb, smooth
        self.bm = bmesh.new()

    def v(self, p):
        return self.bm.verts.new(p)

    def face(self, verts, two_sided=False):
        self.bm.faces.new(verts)
        if two_sided:
            self.bm.faces.new([self.v(q.co) for q in reversed(verts)])

    def poly(self, pts, two_sided=False):
        self.face([self.v(p) for p in pts], two_sided)

    def tris(self):
        return sum(len(f.verts) - 2 for f in self.bm.faces)

    def empty(self):
        return len(self.bm.faces) == 0


def frame(n):
    """(u, v) orthonormés tels que u x v = n."""
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    return u, n.cross(u)


def rot_about(vec, axis, ang):
    return Matrix.Rotation(ang, 3, axis) @ vec


def grow(rng, start, d, length, r0, r1, nseg, tropism=0.0, wiggle=0.1):
    """Polyligne qui part de `start` dans la direction d ; tropism > 0 redresse, < 0 fait pendre."""
    pts, d = [Vector(start)], Vector(d).normalized()
    step = length / nseg
    for _ in range(nseg):
        d = (d + Vector((rng.gauss(0, wiggle), rng.gauss(0, wiggle), rng.gauss(0, wiggle) + tropism))).normalized()
        pts.append(pts[-1] + d * step)
    radii = [r0 + (r1 - r0) * (i / nseg) for i in range(nseg + 1)]
    return pts, radii


def sample(pts, radii, t):
    """Point, direction, rayon à la fraction t (0..1) de la polyligne."""
    f = max(0.0, min(0.9999, t)) * (len(pts) - 1)
    i = int(f)
    u = f - i
    return (pts[i].lerp(pts[i + 1], u), (pts[i + 1] - pts[i]).normalized(), radii[i] + (radii[i + 1] - radii[i]) * u)


def tube(part, pts, radii, sides=6, tip=True):
    """Tube à rayon variable le long d'une polyligne ; l'extrémité haute est fermée en pointe émoussée."""
    n = len(pts)
    tans = []
    for i in range(n):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
        tans.append((b - a).normalized())
    side = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        other = t.cross(side)
        rings.append([part.v(pts[i] + (side * math.cos(k / sides * math.tau) + other * math.sin(k / sides * math.tau)) * max(radii[i], 0.02))
                      for k in range(sides)])
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            part.face((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if tip:
        top = part.v(pts[-1] + tans[-1] * max(radii[-1], 0.05) * 0.8)
        for k in range(sides):
            part.face((rings[-1][k], rings[-1][(k + 1) % sides], top))


def card(part, rng, p, n, s, two_sided=False):
    """Carte-feuille en losange (2 triangles) posée en p, normale ~n, longueur ~s."""
    u, v = frame(n)
    a = rng.uniform(0, math.tau)
    u, v = u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a)
    tilt = rng.uniform(-0.8, 0.8)
    v, nn = v * math.cos(tilt) - n.normalized() * math.sin(tilt), n.normalized() * math.cos(tilt) + v * math.sin(tilt)
    # feuille en losange allongé : pointe, flanc droit, base, flanc gauche (2 triangles)
    jit = lambda: rng.uniform(0.88, 1.12)  # noqa: E731
    pts = [p + v * s * 1.0 * jit(), p + u * s * 0.62 * jit() + v * s * 0.12, p - v * s * 0.6 * jit(), p - u * s * 0.62 * jit() + v * s * 0.12]
    part.poly(pts, two_sided)
    return nn


def ellipsoid_area(rx, ry, rz):
    return 4 * math.pi * (((rx * ry) ** 1.6 + (rx * rz) ** 1.6 + (ry * rz) ** 1.6) / 3) ** (1 / 1.6)


CORE_TRIS = 32
CARD_TRIS = 2


def lobe_core(part, rng, c, rx, ry, rz):
    """Cœur d'un amas : ellipsoïde bosselé de 32 triangles (pôle, 2 anneaux de 8, pôle)."""
    seg, off = 8, rng.uniform(0, math.tau)
    top = part.v(c + Vector((0, 0, rz * rng.uniform(0.95, 1.1))))
    bot = part.v(c + Vector((0, 0, -rz * rng.uniform(0.7, 0.95))))
    rings = []
    for th in (math.radians(52), math.radians(100)):
        ring = []
        for k in range(seg):
            ph = off + k / seg * math.tau
            f = rng.uniform(0.84, 1.14)
            ring.append(part.v(c + Vector((rx * math.sin(th) * math.cos(ph) * f, ry * math.sin(th) * math.sin(ph) * f, rz * math.cos(th) * f))))
        rings.append(ring)
    r1, r2 = rings
    for k in range(seg):
        j = (k + 1) % seg
        part.face((top, r1[k], r1[j]))
        part.face((r1[k], r2[k], r2[j], r1[j]))
        part.face((bot, r2[j], r2[k]))


def lobe_cards(A, B, rng, c, rx, ry, rz, n, smin=0.25, smax=0.8):
    """n cartes de feuillage à la surface de l'amas : dessus clair (B), dessous sombre (A)."""
    if n <= 0:
        return
    area = ellipsoid_area(rx, ry, rz)
    r = (rx + ry) / 2
    s = max(r * smin, min(r * smax, math.sqrt(1.6 * area * 0.85 / (n * 1.0))))
    for _ in range(n):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        if d.z < -0.3 and rng.random() < 0.65:
            d.z = -d.z
        k = rng.uniform(0.97, 1.12)
        p = c + Vector((d.x * rx, d.y * ry, d.z * rz)) * k
        nrm = Vector((d.x / rx, d.y / ry, d.z / rz)).normalized()
        part = B if (nrm.z > 0.12 or rng.random() < 0.12) and rng.random() < 0.92 else A
        card(part, rng, p, nrm, s * rng.uniform(0.8, 1.2))


def tetra(part, p, s, rng):
    """Petit volume de 4 triangles (fruit, braise, baie)."""
    pts = [p + Vector((s, s, s)), p + Vector((s, -s, -s)), p + Vector((-s, s, -s)), p + Vector((-s, -s, s))]
    vs = [part.v(q) for q in pts]
    for f in ((0, 1, 2), (0, 3, 1), (0, 2, 3), (1, 3, 2)):
        part.face([vs[i] for i in f])


def quad_card(part, p, n, s, rng):
    """Carré de 2 triangles tourné vers n (fleur, marque)."""
    u, v = frame(n)
    a = rng.uniform(0, math.tau)
    u, v = u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a)
    part.poly([p + u * s + v * s, p - u * s + v * s, p - u * s - v * s, p + u * s - v * s])


def strand(part, rng, p, length, width, two_sided=True):
    """Lanière pendante (3 triangles, double face) : saule, mousse, brume."""
    side = Vector((rng.gauss(0, 1), rng.gauss(0, 1), 0)).normalized()
    sway = Vector((rng.gauss(0, 0.5), rng.gauss(0, 0.5), 0))
    m = p + sway * length * 0.15 + Vector((0, 0, -length * 0.5))
    e = p + sway * length * 0.3 + Vector((0, 0, -length))
    vs = [part.v(q) for q in (p - side * width, p + side * width, m + side * width * 0.8, m - side * width * 0.8)]
    tip = part.v(e)
    part.face((vs[0], vs[1], vs[2], vs[3]), two_sided)
    part.face((vs[3], vs[2], tip), two_sided)


# ----------------------------------------------------------------------------------------------
# Arbre (conteneur de pièces)
# ----------------------------------------------------------------------------------------------


class Tree:
    def __init__(self, sid, spec, seed):
        self.sid, self.spec, self.seed = sid, spec, seed
        self.rng = random.Random(f"{sid}-{seed}")
        rgb = lambda k, d: tuple(spec.get(k, d))  # noqa: E731
        self.trunk_rgb = rgb("trunk", (112, 80, 52))
        self.parts = {
            "Trunk": Part("Trunk", self.trunk_rgb, smooth=True),
            "Foliage_A": Part("Foliage_A", rgb("a", (60, 110, 46))),
            "Foliage_B": Part("Foliage_B", rgb("b", (100, 156, 58))),
            "Accent": Part("Accent", tuple((spec.get("accent") or {}).get("rgb", (38, 34, 32)))),
        }
        self.budget = spec.get("budget", TREE_BUDGET)
        self.lobes = []  # (centre, rx, ry, rz)
        self.accent_tris = 0

    def p(self, key, default=None):
        return pick(self.rng, self.spec.get(key, default))

    def tris(self):
        return sum(p.tris() for p in self.parts.values())

    def bbox(self):
        pts = [v.co for p in self.parts.values() for v in p.bm.verts]
        zs = [q.z for q in pts]
        rad = max(math.hypot(q.x, q.y) for q in pts)
        return {"hauteur": round(max(zs), 2), "pied": round(min(zs), 2), "rayon_max": round(rad, 2)}


# ----------------------------------------------------------------------------------------------
# Racines, accents, remplissage de feuillage
# ----------------------------------------------------------------------------------------------


def add_roots(T, R, count, rmul=0.5, reach=(1.1, 1.8), zstart=(1.2, 1.9), sides=4):
    rng, tr = T.rng, T.parts["Trunk"]
    a0 = rng.uniform(0, math.tau)
    for k in range(count):
        a = a0 + k * math.tau / count + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        far = R * rng.uniform(*reach)
        z0 = R * rng.uniform(*zstart)
        pts = [d * R * 0.3 + Vector((0, 0, z0)), d * (R + far * 0.4) + Vector((0, 0, z0 * 0.35)), d * (R + far) + Vector((0, 0, -0.5))]
        tube(tr, pts, [R * rmul, R * rmul * 0.55, R * rmul * 0.16], sides)


def fill_lobes(T, budget_extra=0, cs=(0.16, 0.42)):
    """Génère les amas de feuillage de T.lobes en respectant le budget de triangles de l'arbre."""
    rng, A, B = T.rng, T.parts["Foliage_A"], T.parts["Foliage_B"]
    lobes = T.lobes
    if not lobes:
        return
    drape = T.spec.get("drape")
    n_drape = pick(rng, drape[0]) if drape else 0
    drape_tris = len(lobes) * n_drape * 6
    left = T.budget - 12 - T.tris() - T.accent_tris - len(lobes) * CORE_TRIS - drape_tris - budget_extra
    areas = [ellipsoid_area(rx, ry, rz) for _, rx, ry, rz in lobes]
    tot = sum(areas)
    for (c, rx, ry, rz), ar in zip(lobes, areas):
        n = int(left / CARD_TRIS * ar / tot)
        n = max(8, min(n, 170))
        lobe_core(A, rng, c, rx * 0.72, ry * 0.72, rz * 0.72)
        lobe_cards(A, B, rng, c, rx, ry, rz, n, *cs)
        if drape:
            for _ in range(n_drape):
                a = rng.uniform(0, math.tau)
                p = c + Vector((math.cos(a) * rx * 0.9, math.sin(a) * ry * 0.9, -rz * 0.35))
                strand(B, rng, p, rng.uniform(*drape[1]), 0.55)


def add_accents(T):
    """Fruits, fleurs, marques ou braises (pièce Accent)."""
    acc = T.spec.get("accent")
    if not acc:
        return
    rng, part = T.rng, T.parts["Accent"]
    kind, n = acc["kind"], pick(rng, acc["n"])
    if kind in ("fruit", "fleur") and T.lobes:
        for _ in range(n):
            c, rx, ry, rz = rng.choice(T.lobes)
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.6) - 0.3)).normalized()
            p = c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 1.02
            if kind == "fruit":
                tetra(part, p, acc.get("size", 0.38), rng)
            else:
                quad_card(part, p, d, acc.get("size", 0.6), rng)
    elif kind in ("marques", "braises") and T.trunk_data:
        pts, radii = T.trunk_data
        for _ in range(n):
            p, tan, r = sample(pts, radii, rng.uniform(0.04, 0.75))
            a = rng.uniform(0, math.tau)
            side = tan.orthogonal().normalized()
            rad = rot_about(side, tan, a)
            q = p + rad * r * 1.04
            if kind == "marques":
                u = tan.cross(rad).normalized()
                w, h = r * 0.55, rng.uniform(0.1, 0.22)
                part.poly([q - u * w - tan * h, q + u * w - tan * h, q + u * w + tan * h, q - u * w + tan * h])
            else:
                tetra(part, q, rng.uniform(0.2, 0.34), rng)


# ----------------------------------------------------------------------------------------------
# Styles de construction
# ----------------------------------------------------------------------------------------------


def build_broad(T):
    """Feuillus, pins parasols, arbres morts... : tronc (éventuellement fourchu), charpentières, rameaux, amas."""
    s, rng, tr = T.spec, T.rng, T.parts["Trunk"]
    H, R = T.p("H"), T.p("R")
    lean = s.get("lean", 0.1)
    d0 = Vector((rng.uniform(-1, 1) * lean, rng.uniform(-1, 1) * lean, 1))
    fork = rng.random() < s.get("fork_p", 0)
    wig = s.get("wig", 0.09)
    flare = s.get("flare", 1.0)
    spines = []
    if fork:
        fh = T.p("fork_h", (0.35, 0.5))
        pts, radii = grow(rng, (0, 0, -0.6), d0, H * fh + 0.6, R, R * 0.8, 5, 0.05, wig)
        n_lead = T.p("leaders", (2, 3))
        a0 = rng.uniform(0, math.tau)
        base = pts[-1]
        for k in range(n_lead):
            az = a0 + k * math.tau / n_lead + rng.uniform(-0.35, 0.35)
            e = math.radians(rng.uniform(24, 44))
            d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
            L = H * (1 - fh) * rng.uniform(1.0, 1.25)
            lp, lr = grow(rng, base, d, L, R * rng.uniform(0.62, 0.78), R * 0.2, 6, 0.11, wig * 1.2)
            spines.append((lp, lr, 0.22))
            tube(tr, lp, lr, 6)
        trunk_data = (pts, radii)
        tube(tr, pts, [r * m for r, m in zip(radii, (1 + flare, 1 + flare * 0.3, 1 + flare * 0.08, 1, 1, 1))], 7, tip=False)
    else:
        pts, radii = grow(rng, (0, 0, -0.6), d0, H + 0.6, R, R * s.get("taper", 0.45), 8, 0.05, wig)
        mult = [1 + flare, 1 + flare * 0.35, 1 + flare * 0.08] + [1] * 6
        tube(tr, pts, [r * m for r, m in zip(radii, mult)], 7)
        trunk_data = (pts, radii)
        spines.append((pts, radii, T.p("start", (0.35, 0.5))))
    T.trunk_data = trunk_data
    if s.get("roots", 4):
        add_roots(T, R, s.get("roots", 4), s.get("root_mul", 0.5), s.get("root_reach", (1.1, 1.8)), s.get("root_z", (1.2, 1.9)))
    for k in range(s.get("stilts", 0)):
        a = k * math.tau / s["stilts"] + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        z0 = rng.uniform(2.0, 4.0)
        sp = [d * R * 0.4 + Vector((0, 0, z0)), d * R * 2.6 + Vector((0, 0, z0 * 0.8)), d * R * 4.4 + Vector((0, 0, z0 * 0.3)), d * R * 5.4 + Vector((0, 0, -0.5))]
        tube(tr, sp, [R * 0.5, R * 0.38, R * 0.26, R * 0.16], 4)

    nb_total = T.p("nb")
    reach = T.p("reach")
    elev_top, elev_bot = s.get("elev", (40, 75))
    prof = s.get("profile", "round")
    lobe = T.p("lobe", (4, 5)) * LOBE_K
    squash = s.get("squash", 0.65)
    btrop = s.get("btrop", 0.04)
    tips = []
    twig_tips = []
    az = rng.uniform(0, math.tau)
    for si, (sp, sr, start) in enumerate(spines):
        nb = max(2, round(nb_total / len(spines))) if len(spines) > 1 else nb_total
        for k in range(nb):
            t0 = start if len(spines) == 1 else 0.22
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
            elif prof == "umbrella":
                f = 0.8 + 0.3 * tn
            else:
                f = 1.0
            L = reach * f * rng.uniform(0.85, 1.12)
            r0 = max(rad * 0.62, 0.12)
            bp, br = grow(rng, pos, d, L, r0, r0 * 0.2, 4, btrop, 0.1)
            tube(tr, bp, br, 5)
            lr = lobe * rng.uniform(0.85, 1.15) * min(1.15, 0.7 + 0.45 * L / reach)
            tips.append((bp[-1], lr, d))
            twig_tips.append((bp[-1], d, L))
            for _ in range(pick(rng, s.get("nsub", (1, 2)))):
                u = rng.uniform(0.38, 0.85)
                p2, t2, r2 = sample(bp, br, u)
                ax = rot_about(t2.orthogonal().normalized(), t2, rng.uniform(0, math.tau))
                d2 = (rot_about(t2, ax, math.radians(rng.uniform(32, 58) * rng.choice((-1, 1)))) + Vector((0, 0, 0.22))).normalized()
                L2 = L * T.p("sublen", (0.42, 0.6))
                sp2, sr2 = grow(rng, p2, d2, L2, r2 * 0.66, r2 * 0.16, 3, btrop, 0.1)
                tube(tr, sp2, sr2, 4)
                tips.append((sp2[-1], lr * 0.82, d2))
                twig_tips.append((sp2[-1], d2, L2))
            if rng.random() < s.get("fill", 0.4):
                p3, _, _ = sample(bp, br, 0.55)
                tips.append((p3, lr * 0.7, d))
        # sommet de la flèche
        tips.append((sp[-1], lobe * rng.uniform(0.9, 1.1), UP))
        twig_tips.append((sp[-1], UP, reach * 0.6))
    if s.get("twigs"):
        for p, d, L in twig_tips:
            for _ in range(pick(rng, s["twigs"])):
                ax = rot_about(d.orthogonal().normalized(), d, rng.uniform(0, math.tau))
                dd = rot_about(d, ax, math.radians(rng.uniform(25, 60)))
                tp, tr_ = grow(rng, p - d * L * 0.08, dd, L * rng.uniform(0.3, 0.5), 0.2, 0.04, 2, 0.02, 0.15)
                tube(tr, tp, tr_, 3)
    if s.get("nolobes"):
        add_accents(T)
        return
    for p, lr, d in tips:
        c = p + UP * lr * squash * 0.25
        T.lobes.append((c, lr, lr * rng.uniform(0.92, 1.08), lr * squash))
    if rng.random() < s.get("core", 0.0) and tips:
        cx = sum((p for p, _, _ in tips), Vector()) / len(tips)
        T.lobes.append((cx + Vector((0, 0, -lobe * 0.2)), lobe * 1.05, lobe * 1.05, lobe * squash * 1.1))
    acc = s.get("accent")
    T.accent_tris = 0
    if acc:
        n = acc["n"]
        n = n[1] if isinstance(n, tuple) else n
        T.accent_tris = n * (4 if acc["kind"] in ("fruit", "braises") else 2)
    fill_lobes(T)
    add_accents(T)


def build_conifer(T):
    """Étages d'aiguilles : jupes festonnées empilées autour d'un tronc droit."""
    s, rng, tr = T.spec, T.rng, T.parts["Trunk"]
    A, B = T.parts["Foliage_A"], T.parts["Foliage_B"]
    H, R = T.p("H"), T.p("R")
    d0 = Vector((rng.uniform(-1, 1) * s.get("lean", 0.05), rng.uniform(-1, 1) * s.get("lean", 0.05), 1))
    pts, radii = grow(rng, (0, 0, -0.6), d0, H + 0.6, R, R * 0.18, 7, 0.02, 0.03)
    tube(tr, pts, [r * m for r, m in zip(radii, (1.8, 1.25, 1.05) + (1,) * 5)], 7)
    T.trunk_data = (pts, radii)
    add_roots(T, R, s.get("roots", 4), 0.5)
    n = T.p("tiers")
    z0 = H * T.p("start")
    rb = T.p("rbase")
    pw = s.get("pw", 0.9)
    th = s.get("tier_h", 2.3)
    drp = s.get("droop", 1.2)
    lobes = T.p("lobes_n", (7, 8))
    spacing = (H * 0.97 - z0) / max(n - 1, 1)
    for i in range(n):
        t = i / max(n - 1, 1)
        z = z0 + spacing * i + rng.uniform(-0.2, 0.2) * spacing
        p, _, _ = sample(pts, radii, (z + 0.6) / (H + 0.6))
        Rr = rb * (1 - t) ** pw * rng.uniform(0.88, 1.1) + 0.45
        h = spacing * th * (0.8 + 0.4 * (1 - t))
        dr = drp * (0.55 + 0.45 * (Rr / rb)) * rng.uniform(0.8, 1.2)
        N = lobes * 2
        off = rng.uniform(0, math.tau)
        c = Vector((p.x, p.y, z))
        apex = A.v(c + Vector((0, 0, h)))
        under = A.v(c + Vector((0, 0, h * 0.08)))
        ring_in, ring_out = [], []
        for k in range(N):
            ph = off + k / N * math.tau
            cx_, sy_ = math.cos(ph), math.sin(ph)
            fi = rng.uniform(0.85, 1.15)
            ring_in.append(B.v(c + Vector((cx_ * Rr * 0.46 * fi, sy_ * Rr * 0.46 * fi, h * 0.3))))
            if k % 2 == 0:
                rr, dz = Rr * rng.uniform(0.9, 1.12), -dr * rng.uniform(0.8, 1.2)
            else:
                rr, dz = Rr * rng.uniform(0.55, 0.68), dr * 0.12
            ring_out.append(B.v(c + Vector((cx_ * rr, sy_ * rr, dz))))
        # le sommet et le dessous appartiennent à A, la bande éclairée à B : on clone les sommets de jonction par pièce
        top_in = [A.v(v.co) for v in ring_in]
        out_a = [A.v(v.co) for v in ring_out]
        for k in range(N):
            j = (k + 1) % N
            A.face((apex, top_in[k], top_in[j]))
            B.face((ring_in[k], ring_out[k], ring_out[j], ring_in[j]))
            A.face((under, out_a[j], out_a[k]))
    # pointe du sommet
    tip = A.v(Vector((pts[-1].x, pts[-1].y, H + spacing * 1.2)))
    base_ring = [A.v(Vector((pts[-1].x + math.cos(k / 5 * math.tau) * 0.5, pts[-1].y + math.sin(k / 5 * math.tau) * 0.5, H * 0.96))) for k in range(5)]
    for k in range(5):
        A.face((base_ring[k], base_ring[(k + 1) % 5], tip))


def build_column(T):
    """Silhouettes élancées (peuplier, cyprès) : tronc court et colonne d'amas verticaux empilés."""
    s, rng, tr = T.spec, T.rng, T.parts["Trunk"]
    H, R = T.p("H"), T.p("R")
    d0 = Vector((rng.uniform(-1, 1) * s.get("lean", 0.1), rng.uniform(-1, 1) * s.get("lean", 0.1), 1))
    pts, radii = grow(rng, (0, 0, -0.6), d0, H * s.get("trunk_h", 0.5) + 0.6, R, R * 0.5, 5, 0.02, 0.05)
    tube(tr, pts, [r * m for r, m in zip(radii, (1.8, 1.25, 1.05, 1, 1, 1))], 7)
    T.trunk_data = (pts, radii)
    add_roots(T, R, s.get("roots", 4), 0.5)
    n = T.p("n")
    rmax = T.p("rmax")
    z0 = H * s.get("z0", 0.2)
    sq = s.get("squash", 1.6)
    pw = s.get("pw", 0.8)
    for i in range(n):
        t = (i + 0.5) / n
        prof = max(0.2, math.sin(math.pi * t ** s.get("skew", 0.7)) ** pw)
        r = rmax * prof * rng.uniform(0.88, 1.1)
        z = z0 + (H - z0) * t
        c = Vector((rng.gauss(0, 0.12) * rmax + pts[-1].x * t, rng.gauss(0, 0.12) * rmax + pts[-1].y * t, z))
        T.lobes.append((c, r, r * rng.uniform(0.92, 1.08), r * sq))
    fill_lobes(T)
    add_accents(T)


def build_palm(T):
    """Palmier : tronc arqué annelé, couronne de palmes en lanières zigzag, noix."""
    s, rng, tr = T.spec, T.rng, T.parts["Trunk"]
    A, B, acc = T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    H, R = T.p("H"), T.p("R")
    a = rng.uniform(0, math.tau)
    lean = s.get("lean", 0.28)
    d0 = Vector((math.cos(a) * lean, math.sin(a) * lean, 1))
    pts, radii = grow(rng, (0, 0, -0.6), d0, H + 0.6, R, R * 0.55, 8, 0.07, 0.03)
    tube(tr, pts, [r * m for r, m in zip(radii, (1.7, 1.25, 1.05) + (1,) * 6)], 6, tip=False)
    T.trunk_data = (pts, radii)
    top = pts[-1]
    n = T.p("fronds")
    a0 = rng.uniform(0, math.tau)
    for i in range(n):
        az = a0 + i * math.tau / n + rng.uniform(-0.2, 0.2)
        e = math.radians(rng.uniform(25, 105))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        L = T.p("flen")
        fp, _ = grow(rng, top, d, L, 0, 0, 6, -0.2 - 0.12 * (e / 1.5), 0.02)
        side = d.cross(UP)
        side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
        part = A if i % 2 == 0 else B
        wmax = T.p("fwidth")
        verts = []
        for k, p in enumerate(fp):
            t = k / (len(fp) - 1)
            w = wmax * (0.25 + 0.75 * math.sin(math.pi * min(1, t * 1.15 + 0.05))) * (1 - 0.7 * t ** 3)
            f = 1.0 if k % 2 == 0 else 0.5
            verts.append((part.v(p - side * w * f), part.v(p + side * w * f)))
        for k in range(len(verts) - 1):
            part.face((verts[k][0], verts[k][1], verts[k + 1][1], verts[k + 1][0]), True)
        tp = part.v(fp[-1] + (fp[-1] - fp[-2]).normalized() * 1.0)
        part.face((verts[-1][0], verts[-1][1], tp), True)
    for _ in range(s.get("nuts", 4)):
        p = top + Vector((rng.gauss(0, 0.5), rng.gauss(0, 0.5), -0.7))
        tetra(acc, p, 0.45, rng)
    T.lobes = []


STYLES = {"broad": build_broad, "conifer": build_conifer, "column": build_column, "palm": build_palm}

# ----------------------------------------------------------------------------------------------
# Espèces
# ----------------------------------------------------------------------------------------------

R_RIVES, R_CHAMPS, R_SYLVE, R_BRUME = "rives_mareval", "champs_de_sel", "sylve_grise", "brume_noire"
R_COL, R_SABLE, R_COURONNE, R_CENDRES, R_ANTIQUE = "col_noir", "sablerune", "couronne_blanche", "cendres_vives", "antique_couronne"
C_YS, C_SAH, C_THO, C_ORY = "ysmark", "sahrane", "thornavel", "oryndel"

SPECIES = {
    # ---- feuillus tempérés ----
    "chene": dict(famille="feuillus", style="broad", var=3, H=(14, 17), R=(1.5, 1.9), flare=1.1, roots=5, lean=0.12,
                  fork_p=0.4, fork_h=(0.3, 0.4), leaders=(2, 3), nb=(6, 7), start=(0.42, 0.55), elev=(40, 80),
                  reach=(8.5, 10.5), profile="round", btrop=0.06, nsub=(1, 2), sublen=(0.45, 0.6), lobe=(3.0, 3.6),
                  squash=0.55, fill=0.3, core=0.5, trunk=(122, 88, 56), a=(48, 108, 40), b=(96, 164, 54),
                  regions=[R_RIVES, R_CHAMPS, R_ANTIQUE]),
    "hetre": dict(famille="feuillus", style="broad", var=2, H=(15, 18), R=(1.2, 1.5), flare=0.8, roots=4, lean=0.06,
                  nb=(7, 8), start=(0.4, 0.5), elev=(32, 72), reach=(6.5, 8), profile="round", btrop=0.06, nsub=(1, 2),
                  lobe=(3.2, 3.8), squash=0.75, fill=0.4, core=0.6, trunk=(152, 140, 126), a=(44, 98, 50), b=(88, 152, 60),
                  regions=[R_CHAMPS, R_SYLVE]),
    "bouleau": dict(famille="feuillus", style="broad", var=3, H=(18, 22), R=(0.7, 0.85), flare=0.5, roots=3, lean=0.22, wig=0.12,
                    fork_p=0.25, fork_h=(0.5, 0.6), leaders=(2, 2), nb=(6, 8), start=(0.4, 0.5), elev=(24, 58), reach=(4, 5.2),
                    profile="round", btrop=0.03, nsub=(1, 2), lobe=(2.2, 2.7), squash=0.9, fill=0.3, core=0.4,
                    trunk=(224, 218, 206), a=(88, 144, 52), b=(152, 198, 72), accent=dict(kind="marques", n=(14, 20), rgb=(40, 36, 34)),
                    regions=[R_CHAMPS, R_SYLVE, C_YS, R_COURONNE]),
    "erable": dict(famille="feuillus", style="broad", var=2, H=(11, 14), R=(1.3, 1.6), flare=1.3, roots=5, lean=0.15, wig=0.1,
                   fork_p=0.85, fork_h=(0.28, 0.38), leaders=(2, 2), nb=(5, 6), start=(0.3, 0.4), elev=(52, 84), reach=(6.5, 8.5),
                   profile="flat", btrop=0.07, nsub=(1, 2), sublen=(0.5, 0.65), lobe=(3.2, 3.8), squash=0.5, fill=0.4,
                   core=0.4, trunk=(180, 124, 66), a=(36, 124, 30), b=(100, 194, 44), regions=[R_RIVES, R_CHAMPS]),
    "erable_automne": dict(famille="feuillus", style="broad", var=2, H=(14, 17), R=(1.1, 1.35), flare=1.2, roots=5, lean=0.04,
                           wig=0.06, fork_p=0.1, nb=(9, 11), start=(0.3, 0.38), elev=(46, 80), reach=(5, 6.5),
                           profile="cone", btrop=0.06, nsub=(1, 1), sublen=(0.5, 0.65), lobe=(2.8, 3.3), squash=0.5,
                           fill=0.2, core=0.4, trunk=(170, 134, 94), a=(204, 80, 18), b=(250, 164, 34),
                           regions=[R_CHAMPS, R_SYLVE, C_YS]),
    # ---- fruitiers et arbres fleuris ----
    "pommier": dict(famille="fruitiers", style="broad", var=2, H=(6.5, 8), R=(1.0, 1.25), flare=1.0, roots=4, lean=0.2, wig=0.14,
                    fork_p=0.55, fork_h=(0.3, 0.4), leaders=(2, 3), nb=(5, 6), start=(0.35, 0.45), elev=(46, 78), reach=(3.8, 4.8),
                    profile="round", btrop=0.06, nsub=(1, 2), lobe=(2.3, 2.8), squash=0.72, fill=0.4, core=0.5,
                    trunk=(108, 76, 50), a=(58, 116, 42), b=(110, 168, 58),
                    accent=dict(kind="fruit", n=(18, 24), rgb=(200, 44, 38), size=0.34), regions=[R_RIVES, R_CHAMPS]),
    "cerisier": dict(famille="fruitiers", style="broad", var=2, H=(7.5, 9.5), R=(0.9, 1.15), flare=0.9, roots=4, lean=0.2, wig=0.12,
                     fork_p=0.6, fork_h=(0.3, 0.4), leaders=(2, 3), nb=(5, 7), start=(0.35, 0.45), elev=(40, 76), reach=(4, 5.2),
                     profile="round", btrop=0.07, nsub=(1, 2), lobe=(2.5, 3.0), squash=0.68, fill=0.4, core=0.5,
                     trunk=(98, 66, 60), a=(226, 108, 154), b=(254, 192, 216), accent=dict(kind="fleur", n=(10, 16), rgb=(255, 244, 248), size=0.5),
                     regions=[R_RIVES, R_CHAMPS]),
    "tilleul": dict(famille="fruitiers", style="broad", var=2, H=(12, 15), R=(1.2, 1.5), flare=0.9, roots=4, lean=0.08,
                    nb=(7, 8), start=(0.4, 0.5), elev=(34, 70), reach=(5, 6.2), profile="round", btrop=0.06, nsub=(1, 2),
                    lobe=(3.0, 3.5), squash=0.8, fill=0.4, core=0.6, trunk=(124, 102, 80), a=(62, 124, 52), b=(124, 178, 76),
                    regions=[R_CHAMPS, R_ANTIQUE]),
    # ---- conifères ----
    "sapin": dict(famille="coniferes", style="conifer", var=3, H=(24, 30), R=(1.1, 1.4), roots=4, tiers=(13, 15), start=(0.14, 0.2),
                  rbase=(7.5, 8.8), pw=0.95, tier_h=2.8, droop=1.6, lobes_n=(8, 9), trunk=(96, 66, 44), a=(24, 76, 50), b=(52, 126, 76),
                  regions=[R_SYLVE, R_COL, C_YS]),
    "epicea": dict(famille="coniferes", style="conifer", var=3, H=(32, 40), R=(1.0, 1.3), roots=4, tiers=(15, 17), start=(0.14, 0.2),
                   rbase=(5.0, 6.0), pw=0.8, tier_h=3.0, droop=2.6, lobes_n=(7, 8), trunk=(88, 62, 44), a=(30, 72, 56), b=(62, 116, 86),
                   regions=[R_SYLVE, R_COL, C_YS, R_COURONNE]),
    "meleze": dict(famille="coniferes", style="conifer", var=2, H=(26, 32), R=(1.0, 1.2), roots=4, tiers=(10, 12), start=(0.2, 0.28),
                   rbase=(5.5, 6.5), pw=0.75, tier_h=2.6, droop=2.2, lobes_n=(7, 8), trunk=(112, 82, 58), a=(150, 148, 52), b=(218, 198, 86),
                   regions=[R_COL, R_SYLVE, R_COURONNE]),
    "pin_sylvestre": dict(famille="coniferes", style="broad", var=2, H=(19, 24), R=(0.9, 1.1), flare=0.9, roots=4, lean=0.35, wig=0.1,
                          nb=(5, 6), start=(0.68, 0.76), elev=(52, 80), reach=(4.5, 6), profile="round", btrop=0.08, nsub=(1, 2),
                          lobe=(2.6, 3.1), squash=0.45, fill=0.2, core=0.5, trunk=(162, 100, 64), a=(38, 84, 58), b=(78, 134, 82),
                          regions=[R_COL, R_SYLVE, R_RIVES]),
    # ---- silhouettes élancées et pleureurs ----
    "peuplier": dict(famille="elances", style="column", var=2, H=(22, 26), R=(0.85, 1.0), roots=3, trunk_h=0.45, n=(8, 9),
                     z0=0.16, skew=0.8, pw=0.55, squash=1.5, rmax=(3.0, 3.6), lean=0.08, trunk=(152, 142, 124), a=(66, 118, 48), b=(130, 184, 66),
                     regions=[R_CHAMPS, R_RIVES]),
    "cypres": dict(famille="elances", style="column", var=2, H=(18, 22), R=(0.8, 1.0), roots=3, n=(8, 9), trunk_h=0.3, z0=0.12, skew=0.55, pw=0.7,
                   squash=2.1, rmax=(2.3, 2.8), lean=0.06, trunk=(100, 76, 56), a=(28, 70, 48), b=(56, 110, 68),
                   regions=[R_RIVES, R_SABLE, C_SAH]),
    "saule": dict(famille="elances", style="broad", var=2, H=(9, 11), R=(1.6, 1.9), flare=1.2, roots=5, lean=0.5, wig=0.14,
                  fork_p=0.9, fork_h=(0.3, 0.4), leaders=(2, 3), nb=(6, 7), start=(0.3, 0.4), elev=(52, 82), reach=(5, 6),
                  profile="round", btrop=0.02, nsub=(1, 1), lobe=(2.5, 3.0), squash=0.6, fill=0.2, core=0.4, drape=((3, 4), (4.5, 7.5)),
                  trunk=(106, 90, 68), a=(98, 132, 62), b=(162, 190, 90), regions=[R_RIVES, R_CHAMPS, R_BRUME]),
    "brume": dict(famille="elances", style="broad", var=3, H=(15, 20), R=(1.2, 1.6), flare=1.5, roots=6, lean=0.5, wig=0.17,
                        fork_p=0.75, fork_h=(0.3, 0.45), leaders=(2, 3), nb=(5, 7), start=(0.3, 0.42), elev=(46, 82), reach=(5.5, 7.5),
                        profile="round", btrop=0.0, nsub=(1, 2), lobe=(2.7, 3.3), squash=0.5, fill=0.2, core=0.3,
                        drape=((3, 4), (6, 11)), trunk=(70, 64, 74), a=(86, 108, 124), b=(160, 188, 202),
                        accent=dict(kind="fruit", n=(8, 12), rgb=(200, 236, 250), size=0.3), regions=[R_SYLVE, R_BRUME]),
    # ---- côtier, aride ----
    "pin_parasol": dict(famille="cotiers", style="broad", var=2, H=(14, 17), R=(1.0, 1.25), flare=1.0, roots=4, lean=0.4, wig=0.12,
                        fork_p=0.2, fork_h=(0.7, 0.8), leaders=(2, 2), nb=(4, 5), start=(0.78, 0.86), elev=(62, 84), reach=(6, 7.5),
                        profile="umbrella", btrop=0.09, nsub=(1, 2), lobe=(3.3, 3.8), squash=0.36, fill=0.2, core=0.6,
                        trunk=(142, 92, 62), a=(50, 100, 62), b=(92, 144, 78), regions=[R_RIVES, R_SABLE, C_SAH]),
    "olivier": dict(famille="cotiers", style="broad", var=2, H=(5, 6.5), R=(1.4, 1.7), flare=1.3, roots=5, lean=0.5, wig=0.22,
                    fork_p=1.0, fork_h=(0.28, 0.38), leaders=(3, 3), nb=(6, 7), start=(0.3, 0.4), elev=(40, 76), reach=(3.2, 4),
                    profile="round", btrop=0.07, nsub=(1, 2), lobe=(2.0, 2.5), squash=0.7, fill=0.4, core=0.5,
                    trunk=(124, 108, 92), a=(90, 116, 80), b=(160, 184, 128), regions=[R_RIVES, R_SABLE]),
    "acacia": dict(famille="cotiers", style="broad", var=2, H=(10, 12), R=(0.9, 1.1), flare=0.9, roots=4, lean=0.35, wig=0.12,
                   fork_p=1.0, fork_h=(0.5, 0.6), leaders=(3, 3), nb=(4, 5), start=(0.6, 0.7), elev=(66, 86), reach=(6.5, 8),
                   profile="umbrella", btrop=0.1, nsub=(1, 2), lobe=(3.6, 4.2), squash=0.22, fill=0.2, core=0.4,
                   trunk=(100, 78, 58), a=(104, 128, 50), b=(160, 180, 74), regions=[R_SABLE, C_SAH]),
    "palmier": dict(famille="cotiers", style="palm", var=2, H=(13, 17), R=(0.75, 0.9), lean=0.28, fronds=(12, 14), flen=(10, 12.5),
                    fwidth=(1.6, 2.0), nuts=4, trunk=(152, 120, 86), a=(50, 124, 54), b=(104, 176, 72), accent=dict(kind="fruit", n=4, rgb=(98, 66, 40)),
                    regions=[R_SABLE, C_SAH, C_THO, C_ORY]),
    # ---- marais, jungle ----
    "paletuvier": dict(famille="marais_jungle", style="broad", var=2, H=(8, 10), R=(0.9, 1.1), flare=0.4, roots=0, stilts=7, lean=0.3, wig=0.12,
                       nb=(5, 6), start=(0.45, 0.58), elev=(44, 80), reach=(5, 6.5), profile="round", btrop=0.06, nsub=(1, 2),
                       lobe=(2.8, 3.3), squash=0.6, fill=0.3, core=0.5, trunk=(90, 74, 58), a=(34, 84, 60), b=(78, 136, 84),
                       regions=[R_BRUME, C_THO]),
    "jungle": dict(famille="marais_jungle", style="broad", var=2, H=(26, 32), R=(2.5, 3.0), flare=0.5, roots=7, root_mul=0.85,
                         root_reach=(2.6, 3.6), root_z=(1.4, 2.4), lean=0.08, wig=0.07, nb=(7, 9), start=(0.58, 0.68), elev=(46, 78),
                         reach=(10, 12), profile="round", btrop=0.08, nsub=(1, 2), lobe=(4.2, 4.8), squash=0.45, fill=0.3, core=0.4,
                         trunk=(112, 92, 68), a=(22, 88, 46), b=(60, 150, 64), accent=dict(kind="fleur", n=(10, 16), rgb=(226, 64, 72), size=0.7),
                         regions=[C_THO]),
    # ---- morts et maudits ----
    "mort": dict(famille="morts", style="broad", var=3, H=(10, 15), R=(1.0, 1.4), flare=1.0, roots=5, lean=0.5, wig=0.18,
                       fork_p=0.5, fork_h=(0.35, 0.55), leaders=(2, 3), nb=(5, 7), start=(0.3, 0.5), elev=(30, 80), reach=(5, 7.5),
                       profile="round", btrop=0.04, nsub=(1, 2), twigs=(2, 3), nolobes=True, trunk=(116, 108, 98),
                       regions=[R_BRUME, R_SYLVE, R_CENDRES, R_COURONNE, R_ANTIQUE]),
    "cendre": dict(famille="morts", style="broad", var=2, H=(11, 15), R=(1.0, 1.3), flare=1.1, roots=5, lean=0.4, wig=0.16,
                         fork_p=0.6, fork_h=(0.3, 0.5), leaders=(2, 3), nb=(5, 6), start=(0.3, 0.45), elev=(30, 78), reach=(5, 7),
                         profile="round", btrop=0.03, nsub=(1, 2), twigs=(2, 3), nolobes=True, trunk=(50, 44, 46),
                         accent=dict(kind="braises", n=(14, 22), rgb=(250, 112, 30)), regions=[R_CENDRES, C_ORY]),
}

FAMILLES = {
    "feuillus": "Feuillus tempérés",
    "fruitiers": "Fruitiers, arbres fleuris et tilleuls",
    "coniferes": "Conifères",
    "elances": "Silhouettes élancées, pleureurs et arbres de brume",
    "cotiers": "Côte et zones arides",
    "marais_jungle": "Marais et jungle",
    "morts": "Arbres morts et brûlés",
}


def build_tree(sid, seed):
    spec = SPECIES[sid]
    T = Tree(sid, spec, seed)
    T.trunk_data = None
    STYLES[spec["style"]](T)
    return T


# ----------------------------------------------------------------------------------------------
# Scène Blender : instanciation, export, rendu
# ----------------------------------------------------------------------------------------------


def make_material(name, rgb):
    mat = bpy.data.materials.new(name)
    try:
        mat.use_nodes = True
    except Exception:  # noqa: BLE001
        pass
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in rgb], 1)
    bsdf.inputs["Roughness"].default_value = 0.92
    return mat


def instantiate(parts, name, loc=(0, 0, 0)):
    """Crée l'objet racine `name` et un mesh par pièce non vide. Consomme les bmesh."""
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    root.location = loc
    for part in parts.values():
        if part.empty():
            part.bm.free()
            continue
        bm = part.bm
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        if part.smooth:
            for f in bm.faces:
                f.smooth = True
        mesh = bpy.data.meshes.new(part.name)
        bm.to_mesh(mesh)
        bm.free()
        mesh.materials.append(make_material(part.name, part.rgb))
        obj = bpy.data.objects.new(part.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = root
    return root


def export_glb(path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True)


def render_grid(path, items, cols=6, res=(1800, 1000), samples=28, view_elev=30):
    """items : liste de (parts, nom). Rend une grille sur fond de ciel, sol gris."""
    radii = [max([math.hypot(v.co.x, v.co.y) for p in parts.values() for v in p.bm.verts] or [4]) for parts, _ in items]
    heights = [max([v.co.z for p in parts.values() for v in p.bm.verts] or [10]) for parts, _ in items]
    spacing = (sum(radii) / len(radii) + max(radii)) / 2 * 1.7 + 3
    row_gap = spacing * 1.45
    reset()
    scene = bpy.context.scene
    rows = math.ceil(len(items) / cols)
    width = min(cols, len(items)) * spacing
    for i, (parts, name) in enumerate(items):
        r, c = divmod(i, cols)
        n_in_row = min(cols, len(items) - r * cols)
        x = (c - (n_in_row - 1) / 2) * spacing
        instantiate(parts, name, (x, r * row_gap, 0))
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.samples = samples
    scene.cycles.device = "CPU"
    if "--fast" in sys.argv:
        samples, res = 6, (1100, 620)
        scene.cycles.samples = samples
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.16, 0.42, 0.9, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 2.6
    sun.rotation_euler = (math.radians(48), 0, math.radians(32))
    scene.collection.objects.link(sun)
    ground = bpy.data.meshes.new("sol")
    s = 3000
    ground.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    ground.materials.append(make_material("sol", (122, 118, 108)))
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.lens = 50
    cam.data.clip_end = 6000
    cy = (rows - 1) * row_gap / 2
    ratio = res[0] / res[1]
    el = math.radians(view_elev)
    vert = (rows * row_gap * math.sin(el) + max(heights) * math.cos(el)) / 2
    dist = max(width / 2 * 1.12 / 0.36, vert * 1.0 / (0.36 / ratio))
    target = Vector((0, cy, max(heights) * 0.35))
    cam.location = target + Vector((0, -math.cos(el), math.sin(el))) * dist
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ----------------------------------------------------------------------------------------------
# Manifeste
# ----------------------------------------------------------------------------------------------


def update_manifest(categorie, modeles, meta=None):
    os.makedirs(OUT, exist_ok=True)
    data = {}
    if os.path.exists(MANIFEST):
        with open(MANIFEST, encoding="utf-8") as f:
            data = json.load(f)
    data["version"] = 1
    data["unite"] = "1 unité = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut)"
    data["pieces"] = {
        "Trunk": "bois : tronc, branches, racines, tiges",
        "Foliage_A": "feuillage de base (sombre)",
        "Foliage_B": "feuillage éclairé (clair)",
        "Accent": "facultatif : fruits, fleurs, marques, braises",
    }
    kept = [m for m in data.get("modeles", []) if m["categorie"] != categorie]
    data["modeles"] = kept + modeles
    data.setdefault("resume", {})[categorie] = meta or {}
    data["modeles"].sort(key=lambda m: (m["categorie"], m["id"]))
    with open(MANIFEST, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


# ----------------------------------------------------------------------------------------------


def args():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = None
    if "--only" in a:
        only = set(a[a.index("--only") + 1].split(","))
    return only, "--no-render" in a


def opt(name, default=None):
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return a[a.index(name) + 1] if name in a else default


def main():
    global PREVIEWS
    only, no_render = args()
    PREVIEWS = opt("--prev-dir", PREVIEWS)
    os.makedirs(PREVIEWS, exist_ok=True)
    modeles, familles = [], {}
    for sid, spec in SPECIES.items():
        if only and sid not in only:
            continue
        for seed in range(1, spec["var"] + 1):
            name = f"Arbre_{sid}_{seed:02d}"
            T = build_tree(sid, seed)
            tris = {k: p.tris() for k, p in T.parts.items() if not p.empty()}
            total = sum(tris.values())
            assert total <= TREE_BUDGET, f"{name} : {total} triangles"
            box = T.bbox()
            colors = {k: list(p.rgb) for k, p in T.parts.items() if not p.empty()}
            if "--previews-only" not in sys.argv:
                reset()
                instantiate(T.parts, name)
                export_glb(os.path.join(OUT, name + ".glb"))
            modeles.append({
                "id": name, "categorie": "arbre", "fichier": name + ".glb", "espece": sid, "famille": spec["famille"], "graine": seed,
                "regions": spec["regions"], "triangles": {"total": total, **tris}, "taille": box, "couleurs_defaut": colors,
            })
            familles.setdefault(spec["famille"], []).append((sid, seed))
            print(f"{name:28s} {total:5d} tris  h={box['hauteur']:5.1f}  r={box['rayon_max']:5.1f}  {tris}")
    tot = [m["triangles"]["total"] for m in modeles]
    if not only and "--previews-only" not in sys.argv:
        update_manifest("arbre", modeles, {"modeles": len(modeles), "triangles_min": min(tot), "triangles_max": max(tot),
                                           "budget": TREE_BUDGET, "especes": len(SPECIES)})
    print(f"== {len(modeles)} arbres, triangles min {min(tot)} max {max(tot)}")
    if no_render:
        return
    for fam, lst in familles.items():
        items = []
        for sid, seed in lst:
            T = build_tree(sid, seed)
            items.append((T.parts, f"{sid}_{seed:02d}"))
        render_grid(os.path.join(PREVIEWS, f"{fam}.png"), items, cols=int(opt("--cols", min(6, max(3, math.ceil(len(items) / 2))))))
        print("aperçu", fam, len(items))


if __name__ == "__main__":
    main()
