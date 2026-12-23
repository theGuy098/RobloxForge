"""Buissons et rochers « premier plan » (agent nature_premium, 2e passe), peints en NIVEAUX DE GRIS.

Usage :
  bash tools/verrou_blender.sh "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python art/blender/carte/nature_p1_petits.py -- --pilot houx,bruyere,eglantier,rocher_gros

Pieces par role (le biome les teinte avec Part.Color, Color blanc cote GLB) :
  buissons : Tige, Feuilles_ombre, Feuilles_lumiere, Fleurs      rochers : Pierre, Mousse
Le gris est ecrit par sommet (attribut Color, valeur sRGB telle quelle, sans conversion lineaire : mesure du pilote, brief_villes).
Pied en z=0 (racines a -0,2), Z haut dans Blender ; ATTENTION : l'avant du modele doit etre a +Z dans le GLB (voir ORIENTATION).
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import nature_premium as NP  # noqa: E402
import nature_plan1 as P1  # noqa: E402
from nature_premium import Mdl, TAU, LDIR, tube  # noqa: E402

OUT, PREV = NP.OUT, NP.PREV
Z = Vector((0, 0, 1))
GRAY = {  # (min, max) selon l'eclairage ; AO = assombrit le bas
    "Tige": (0.40, 0.82), "Feuilles_ombre": (0.34, 0.62), "Feuilles_lumiere": (0.66, 1.0), "Fleurs": (0.78, 1.0),
    "Pierre": (0.40, 0.95), "Mousse": (0.60, 0.96),
}


class GM(Mdl):
    """Mdl + gris par triangle (calcule depuis la normale, la hauteur et un bruit)."""

    def __init__(self, name, H, rng, quant=False):
        super().__init__(name)
        self.g = {}
        self.H = H
        self.rng = rng
        self.quant = quant
        self.gfix = None

    def tri(self, role, a, b, c, ref=None):
        n = (b - a).cross(c - a)
        if n.length < 1e-7:
            return
        if ref is not None and n.dot((a + b + c) / 3 - ref) < 0:
            b, c = c, b
            n = -n
        nn = n.normalized()
        z = (a.z + b.z + c.z) / 3
        if callable(role):
            role = role(nn, z)
        lo, hi = GRAY[role]
        sh = 0.5 + 0.5 * nn.dot(LDIR)
        sh = max(0.0, min(1.0, sh * (0.82 + 0.18 * max(0.0, min(1.0, z / max(self.H, 1e-3)))) + self.rng.uniform(-0.07, 0.07)))
        if self.quant:
            sh = 0.12 if sh < 0.38 else (0.55 if sh < 0.72 else 0.95)
        g = lo + (hi - lo) * sh
        if self.gfix is not None:
            g = self.gfix
        self.t.setdefault(role, []).append((a, b, c))
        self.g.setdefault(role, []).append(g)


# ------------------------------------------------------------------------------------------ feuilles
def _frame(axis, pn, rng):
    axis = axis.normalized()
    pn = P1.rot_about(pn, axis, rng.uniform(-0.5, 0.5))
    perp = axis.cross(pn)
    if perp.length < 1e-3:
        perp = axis.cross(Vector((1, 0.2, 0)))
    perp.normalize()
    nu = perp.cross(axis).normalized()
    if nu.dot(pn) < 0:
        nu = -nu
    return axis, perp, nu


def leaf_role(nu, bias, thr=0.12):
    return "Feuilles_lumiere" if nu.dot(LDIR) + bias > thr else "Feuilles_ombre"


def leaf_simple(m, rng, base, axis, L, Wd, fold, pn, bias=0.0):
    axis, perp, nu = _frame(axis, pn, rng)
    tip = base + axis * L
    mid = base + axis * L * 0.42
    s1 = mid + perp * Wd * 0.5 - nu * fold * Wd
    s2 = mid - perp * Wd * 0.5 - nu * fold * Wd
    role = leaf_role(nu, bias)
    ref = mid - nu * 6
    m.tri(role, base, s1, tip, ref)
    m.tri(role, base, tip, s2, ref)


def leaf_holly(m, rng, base, axis, L, Wd, fold, pn, bias=0.0):
    """Feuille de houx : hexagone epineux (6 triangles) plie le long de la nervure."""
    axis, perp, nu = _frame(axis, pn, rng)
    prof = [(0.30, 0.38), (0.62, 0.50)]
    ctr = base + axis * L * 0.45 + nu * fold * Wd * 0.7
    P = [base]
    for u, v in prof:
        P.append(base + axis * L * u + perp * Wd * v - nu * fold * Wd * (v / 0.5))
    P.append(base + axis * L)
    for u, v in reversed(prof):
        P.append(base + axis * L * u - perp * Wd * v - nu * fold * Wd * (v / 0.5))
    role = leaf_role(nu, bias, 0.05)
    ref = ctr - nu * 6
    for i in range(len(P)):
        m.tri(role, ctr, P[i], P[(i + 1) % len(P)], ref)


def tuft2(m, rng, c, R, n, leaffn, lk=0.65, wk=0.6, fold=0.16, flat=0.85, bias=0.0, kernel=0.55, upb=0.35, sx=1.0):
    if kernel > 0:
        m.gfix = 0.50
        NP.blob(m, rng, c, (R * kernel * sx, R * kernel * sx, R * kernel * flat), "ico", 0, 0.2, lambda n_, z: "Feuilles_ombre", yaw=rng.random() * TAU)
        m.gfix = None
    for u in P1.fib(n, rng):
        if u.z < -0.3 and rng.random() < 0.6:
            continue
        p = c + Vector((u.x * R * sx, u.y * R * sx, u.z * R * flat))
        axis = (u + Z * upb * (1.0 if u.z > -0.2 else 0.3) + Vector((rng.uniform(-.25, .25), rng.uniform(-.25, .25), rng.uniform(-.2, .2)))).normalized()
        L = R * lk * rng.uniform(0.8, 1.25)
        leaffn(m, rng, p - axis * L * 0.5, axis, L, L * wk * rng.uniform(0.85, 1.15), fold, (u + Z * 0.55).normalized(), bias + 0.2 * u.z)


def cluster(m, rng, p, nrm, r, n=3, role="Fleurs"):
    """Grappe de baies : n petits octaedres groupes."""
    for i in range(n):
        q = p + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.6, 0.6))) * r * 1.1
        NP.blob(m, rng, q, (r, r, r * 1.05), "octa", 0, 0.12, lambda n_, z: "Fleurs")


def spike(m, rng, p, d, L, r, role="Fleurs"):
    """Epi de fleurs : cone effile a 3 faces (3 triangles)."""
    d = d.normalized()
    a = d.cross(Vector((0.3, 0.7, 0.2))).normalized()
    b = d.cross(a)
    ring = [p + (a * math.cos(TAU * k / 3) + b * math.sin(TAU * k / 3)) * r for k in range(3)]
    tip = p + d * L
    for k in range(3):
        m.tri(role, ring[k], ring[(k + 1) % 3], tip, p + d * L * 0.3)


def flower5(m, rng, c, nrm, r):
    """Fleur a 5 petales : cuvette de 5 triangles + 5 petales de bord (10 triangles)."""
    nrm = nrm.normalized()
    a = nrm.cross(Vector((0.2, 0.6, 0.7))).normalized()
    b = nrm.cross(a)
    ring = [c + (a * math.cos(TAU * k / 5) + b * math.sin(TAU * k / 5)) * r + nrm * r * 0.1 for k in range(5)]
    out = [c + (a * math.cos(TAU * (k + 0.5) / 5) + b * math.sin(TAU * (k + 0.5) / 5)) * r * 1.35 + nrm * r * 0.18 for k in range(5)]
    cc = c - nrm * r * 0.08
    for k in range(5):
        m.tri("Fleurs", cc, ring[k], ring[(k + 1) % 5], cc - nrm * 4)
        m.tri("Fleurs", ring[k], out[k], ring[(k + 1) % 5], c - nrm * 4)


def stem(m, rng, pts, rad, sides=4):
    tube(m, "Tige", pts, rad, sides, twist=0.5, cap_end=False)


# ------------------------------------------------------------------------------------------ buissons
def curve_pts(d, R, H, zb, rise, k, n=6, lean=1.0):
    """Cane arquee : monte (rise*H) puis retombe a distance R*k."""
    out = []
    for i in range(n):
        t = i / (n - 1)
        r = R * k * (t ** 0.95) * lean
        z = zb + H * rise * (4 * t * (1 - t) * 0.92 + 0.35 * t * (1 - t)) - H * 0.18 * t * t * (1 if t > 0.6 else 0)
        out.append(d * r + Vector((0, 0, z)))
    return out


def houx(nm, X, Zd, H, rng, dens=1.0):
    m = GM(nm, H, rng)
    R = max(X, Zd) / 2
    a0 = rng.random() * TAU
    for i in range(4):
        a = a0 + TAU * i / 4 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        stem(m, rng, [d * R * 0.10 + Vector((0, 0, -0.25)), d * R * 0.20 + Z * H * 0.26, d * R * 0.30 + Z * H * 0.48], [R * 0.08, R * 0.06, R * 0.04], 5)
    cfg = dict(leaffn=leaf_holly, lk=0.95, wk=0.62, fold=0.20, flat=0.85, kernel=0.36)
    for i in range(5):
        a = a0 + TAU * (i + 0.5) / 5 + rng.uniform(-0.2, 0.2)
        d = Vector((math.cos(a), math.sin(a), 0))
        tuft2(m, rng, d * R * 0.52 + Z * H * rng.uniform(0.38, 0.50), R * 0.55, int(20 * dens), bias=-0.05, **cfg)
    tuft2(m, rng, Z * H * 0.72, R * 0.50, int(18 * dens), bias=0.14, upb=0.7, **cfg)
    for i in range(2):
        a = a0 + TAU * i / 2 + 0.7
        d = Vector((math.cos(a), math.sin(a), 0))
        tuft2(m, rng, d * R * 0.80 + Z * H * 0.20, R * 0.36, int(13 * dens), bias=-0.2, **cfg)
    for i in range(6):  # grappes de baies, a l'exterieur des touffes
        a = rng.random() * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        cluster(m, rng, d * R * rng.uniform(0.78, 1.0) + Z * H * rng.uniform(0.24, 0.62), d, R * 0.05, 3)
    return m


def bruyere(nm, X, Zd, H, rng, dens=1.0):
    m = GM(nm, H, rng)
    R = max(X, Zd) / 2
    m.gfix = 0.52
    NP.blob(m, rng, Z * H * 0.24, (R * 0.50, R * 0.50, H * 0.20), "ico", 0, 0.2, lambda n_, z: "Feuilles_ombre", zmin=-0.2)
    m.gfix = None
    c0 = Z * H * 0.12
    for u in P1.fib(int(54 * dens), rng):
        if u.z < 0.10:
            continue
        sx, sz = R * 0.92, H * 0.80
        p = c0 + Vector((u.x * sx, u.y * sx, u.z * sz)) * rng.uniform(0.82, 1.0)
        out = Vector((u.x, u.y, u.z * 1.4)).normalized()
        a = u.cross(Z)
        a = a.normalized() if a.length > 0.05 else Vector((1, 0, 0))
        stem(m, rng, [p - out * H * 0.16, p], [R * 0.022, R * 0.014], 3)
        for s in (-1, 0, 1):
            dd = (out + a * s * 0.34).normalized()
            spike(m, rng, p + a * s * R * 0.03, dd, H * (0.26 if s == 0 else 0.20), R * 0.052)
        for s in (-1, 1):
            ax = (out * 0.6 + a * s * 0.7 - Z * 0.1).normalized()
            leaf_simple(m, rng, p - out * H * 0.08, ax, H * 0.16, H * 0.05, 0.1, (out + Z * 0.5).normalized(), bias=0.05 + 0.2 * u.z)
    return m


def eglantier(nm, X, Zd, H, rng, dens=1.0):
    m = GM(nm, H, rng)
    R = max(X, Zd) / 2
    nc = 6
    a0 = rng.random() * TAU
    for i in range(nc):
        a = a0 + TAU * i / nc + rng.uniform(-0.25, 0.25)
        d = Vector((math.cos(a), math.sin(a), 0))
        side = d.cross(Z).normalized()
        k = rng.uniform(0.80, 1.05)
        rise = rng.uniform(0.85, 1.05)
        P = curve_pts(d, R, H, -0.25, rise, k, 7, lean=1.0)
        tube(m, "Tige", P, [R * 0.050, R * 0.042, R * 0.034, R * 0.028, R * 0.022, R * 0.016, R * 0.010], 4, twist=0.5, cap_end=False)
        for j in range(2, 7):
            tg = (P[j] - P[j - 1]).normalized()
            for s in ((-1, 1) if j % 2 == 0 else (1,)):
                ax = (side * s * 0.8 + tg * 0.55 + Z * 0.30).normalized()
                L = R * 0.42 * rng.uniform(0.9, 1.15)
                pet = P[j] + ax * L * 0.35
                for aa, ll in ((0.0, 1.0), (0.8, 0.8), (-0.8, 0.8)):
                    axq = P1.rot_about(ax, Z, aa)
                    leaf_simple(m, rng, pet, axq, L * 0.60 * ll, L * 0.42 * ll, 0.16, (Z + side * s * 0.3 + d * 0.3).normalized(), bias=0.04 * j - 0.1)
        for jj, pr in ((4, 0.8), (5, 0.9), (6, 1.0), (3, 0.5)):
            if rng.random() < pr:
                flower5(m, rng, P[jj] + Z * R * 0.10 + side * R * rng.uniform(-0.1, 0.1), (Z * 1.0 + d * 0.5).normalized(), R * 0.115)
        if i % 2 == 1:
            cluster(m, rng, P[5] + Z * R * 0.02 + side * R * 0.08, d, R * 0.035, 3)
    return m


# ------------------------------------------------------------------------------------------ rochers
def rocher_gros(nm, X, Zd, H, rng, dens=1.0):
    m = GM(nm, H, rng, quant=True)
    n = 10
    z = -0.35
    prof = [(1.00, 0.34), (0.80, 0.27), (0.60, 0.22), (0.38, 0.18)]
    sx, sy = X / 2, Zd / 2
    ph = rng.random() * TAU
    cx, cy = 0.0, 0.0
    for li, (rf, hf) in enumerate(prof):
        h = H * hf * rng.uniform(0.95, 1.2)
        ph += rng.uniform(0.15, 0.9)
        rj = [rng.uniform(0.72, 1.12) for _ in range(n)]
        tx, ty = rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12)  # inclinaison du banc

        def ring(zz, k, ox, oy, tilt=0.0):
            pts = []
            for q in range(n):
                x = ox + math.cos(ph + TAU * q / n) * sx * rf * k * rj[q]
                y = oy + math.sin(ph + TAU * q / n) * sy * rf * k * rj[q]
                pts.append(Vector((x, y, zz + (tx * (x - ox) + ty * (y - oy)) * tilt + rng.uniform(-0.18, 0.18))))
            return pts

        ox, oy = cx + rng.uniform(-0.10, 0.10) * X * rf, cy + rng.uniform(-0.10, 0.10) * Zd * rf
        rb = ring(z, 1.0, cx, cy)
        rm = ring(z + h * 0.5, 1.06, cx, cy, 0.4)
        rt = ring(z + h, 0.88, ox, oy, 1.0)
        ctr = Vector((ox + rng.uniform(-0.1, 0.1) * X * 0.1, oy + rng.uniform(-0.1, 0.1) * Zd * 0.1, z + h + h * 0.12))
        ref0 = Vector((cx, cy, z + h * 0.5))
        for q in range(n):
            q2 = (q + 1) % n
            for (A, B) in ((rb, rm), (rm, rt)):
                m.tri("Pierre", A[q], A[q2], B[q2], ref0)
                m.tri("Pierre", A[q], B[q2], B[q], ref0)
            ang = ph + TAU * (q + 0.5) / n
            moss = math.sin(2.6 * ang + li * 1.7) > (-0.80 if li >= 1 else 0.20)
            m.tri("Mousse" if moss else "Pierre", rt[q], rt[q2], ctr, ctr - Z * 4)
        z = z + h * 0.84
        cx, cy = ox, oy
    # gros bloc incline a la base + eclats
    NP.blob(m, rng, Vector((X * 0.36, -Zd * 0.20, H * 0.22)), (X * 0.15, Zd * 0.13, H * 0.30), "ico", 1, 0.30, lambda n_, zz: "Pierre", yaw=rng.random() * TAU,
            tilt=(0.3, -0.25), zmin=-0.3)
    for i in range(3):
        a = rng.random() * TAU + i * 2.1
        c = Vector((math.cos(a) * X * 0.60, math.sin(a) * Zd * 0.60, 0.3))
        NP.blob(m, rng, c, (X * 0.06, Zd * 0.05, H * 0.07), "ico", 0, 0.3, lambda n_, zz: "Pierre", zmin=-0.3)
    return m


# ------------------------------------------------------------------------------------------ catalogue
SPECIES = {
    "houx": dict(fn=houx, X=5.6, Z=5.2, H=5.6, tris=(500, 900), name="Buisson_houx_01",
                 pal=dict(Tige=[92, 76, 60], Feuilles_ombre=[26, 70, 42], Feuilles_lumiere=[72, 128, 64], Fleurs=[206, 40, 44])),
    "bruyere": dict(fn=bruyere, X=2.9, Z=2.9, H=3.0, tris=(400, 800), name="BuissonC_bruyere_03",
                    pal=dict(Tige=[98, 72, 54], Feuilles_ombre=[62, 92, 50], Feuilles_lumiere=[112, 152, 66], Fleurs=[176, 112, 196])),
    "eglantier": dict(fn=eglantier, X=5.5, Z=4.2, H=5.3, tris=(400, 800), name="BuissonC_eglantier_01",
                      pal=dict(Tige=[112, 68, 58], Feuilles_ombre=[44, 102, 52], Feuilles_lumiere=[96, 158, 70], Fleurs=[242, 136, 176])),
    "rocher_gros": dict(fn=rocher_gros, X=26.2, Z=27.2, H=10.4, tris=(250, 500), name="rocher_gros_a",
                        pal=dict(Pierre=[128, 124, 118], Mousse=[84, 124, 52])),
}


def build(key, dens=None):
    S = SPECIES[key]
    lo, hi = S["tris"]
    d = dens or 1.0
    for _ in range(5):
        m = S["fn"](S["name"], S["X"], S["Z"], S["H"], random.Random(key), d)
        n = m.count()
        if lo <= n <= hi:
            break
        d *= max(0.5, min(1.8, ((lo + hi) / 2 - 180) / max(n - 180, 1)))
    return m, S["pal"], d


# ------------------------------------------------------------------------------------------ rendu / export
def render_mat(name, rgb, foliage):
    mt = bpy.data.materials.get("R" + name) or bpy.data.materials.new("R" + name)
    mt.use_nodes = True
    nt = mt.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    pr = nt.nodes.new("ShaderNodeBsdfPrincipled")
    at = nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "Color"
    gm = nt.nodes.new("ShaderNodeGamma")
    gm.inputs["Gamma"].default_value = 2.2
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.blend_type = "MULTIPLY"
    mx.inputs[0].default_value = 1.0
    mx.inputs[6].default_value = (NP.lin(rgb[0]), NP.lin(rgb[1]), NP.lin(rgb[2]), 1)
    nt.links.new(at.outputs["Color"], gm.inputs["Color"])
    nt.links.new(gm.outputs[0], mx.inputs[7])
    nt.links.new(mx.outputs[2], pr.inputs["Base Color"])
    pr.inputs["Roughness"].default_value = 0.8 if foliage else 0.95
    if not foliage:
        nt.links.new(pr.outputs[0], out.inputs[0])
        return mt
    tr = nt.nodes.new("ShaderNodeBsdfTranslucent")
    nt.links.new(mx.outputs[2], tr.inputs["Color"])
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.inputs[0].default_value = 0.40
    nt.links.new(pr.outputs[0], mix.inputs[1])
    nt.links.new(tr.outputs[0], mix.inputs[2])
    tp = nt.nodes.new("ShaderNodeBsdfTransparent")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    cull = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(geo.outputs["Backfacing"], cull.inputs[0])
    nt.links.new(mix.outputs[0], cull.inputs[1])
    nt.links.new(tp.outputs[0], cull.inputs[2])
    nt.links.new(cull.outputs[0], out.inputs[0])
    return mt


def realize_gray(m, pal, loc, parent, render=True):
    root = bpy.data.objects.new(parent, None)
    bpy.context.scene.collection.objects.link(root)
    root.location = loc
    for role, tris in m.t.items():
        verts, faces, cols = [], [], []
        for t, g in zip(tris, m.g[role]):
            i = len(verts)
            verts += [tuple(p) for p in t]
            faces.append((i, i + 1, i + 2))
            cols += [g] * 3
        me = bpy.data.meshes.new(f"{m.name}_{role}")
        me.from_pydata(verts, [], faces)
        me.update()
        ca = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        for k, g in enumerate(cols):
            ca.data[k].color = (g, g, g, 1.0)
        if render:
            me.materials.append(render_mat(f"{m.name}_{role}", pal[role], role in ("Feuilles_ombre", "Feuilles_lumiere", "Fleurs")))
        else:
            mt = bpy.data.materials.get("blanc") or bpy.data.materials.new("blanc")
            mt.use_nodes = True
            mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (1, 1, 1, 1)
            me.materials.append(mt)
        ob = bpy.data.objects.new(role, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = root
    return root


def export_glb(m, pal, nom, path):
    NP.clear()
    r = realize_gray(m, pal, (0, 0, 0), "Carte_" + nom, render=False)
    bpy.ops.object.select_all(action="DESELECT")
    r.select_set(True)
    for c in r.children:
        c.select_set(True)
    try:
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_vertex_color="ACTIVE")
    except TypeError:
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True)


def pilot(key):
    NP.clear()
    m, pal, dens = build(key)
    os.makedirs(PREV, exist_ok=True)
    lo, hi = m.bbox()
    realize_gray(m, pal, (0, 0, 0), "Carte_" + m.name)
    W = max(hi.x - lo.x, hi.y - lo.y)
    NP.human(Vector((-W * 0.55 - 1.2, -W * 0.15, 0)))
    cam = NP.setup_scene((600, 560))
    sun = bpy.data.objects["soleil"]
    sun.data.energy = 3.4
    H = hi.z
    tgt = (0, 0, H * 0.45)
    d = max(W, H) * 1.9
    tmp = []
    views = [((0, -d, H * 0.55), tgt, 50), ((d * 0.72, -d * 0.72, H * (2.2 if key.startswith('rocher') else 0.8)), tgt, 50), ((-3, -(25 + W / 2), 6), (0, 0, H * 0.4), 28)]
    for i, (p, t, ln) in enumerate(views):
        f = os.path.join(PREV, f"_q{i}.png")
        NP.shoot(cam, p, t, ln, f)
        tmp.append(f)
    P1.backlight(sun)
    f = os.path.join(PREV, "_q3.png")
    NP.shoot(cam, (1, -(max(d * 0.9, 9)), H * 0.5), (0, 0, H * 0.4), 40, f)
    tmp.append(f)
    NP.stitch(tmp, os.path.join(PREV, f"p1_{key}.png"), 2)
    for f in tmp:
        os.remove(f)
    os.makedirs(OUT, exist_ok=True)
    export_glb(m, pal, m.name, os.path.join(OUT, f"p1_{key}.glb"))
    return m, dens


def dump(key):
    import json
    NP.clear()
    m, pal, dens = build(key)
    d = {r: [[[round(c, 4) for c in p] for p in t] + [round(g, 4)] for t, g in zip(m.t[r], m.g[r])] for r in m.t}
    os.makedirs(OUT, exist_ok=True)
    json.dump({"nom": m.name, "pal": pal, "tris": d}, open(os.path.join(OUT, f"_dump_{key}.json"), "w"))
    print("DUMP", key, m.count(), {r: len(t) for r, t in m.t.items()})


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--dump" in a:
        for k in a[a.index("--dump") + 1].split(","):
            dump(k)
    elif "--pilot" in a:
        for k in a[a.index("--pilot") + 1].split(","):
            m, dens = pilot(k)
            print("PILOT", k, m.count(), {r: len(t) for r, t in m.t.items()}, "dens", round(dens, 2))


if __name__ == "__main__":
    main()
