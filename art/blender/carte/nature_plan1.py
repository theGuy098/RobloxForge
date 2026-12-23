"""Nature « premier plan » (agent nature_premium, 2e passe) : arbres a touffes separees portees par de vraies branches.

Usage (racine du depot) :
  bash tools/verrou_blender.sh "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python art/blender/carte/nature_plan1.py -- --pilot orme,saule,cedre,noisetier

Principe : chaque houppier = 8 a 14 touffes. Une touche = un coeur sombre peu detaille (Foliage_A) + une couronne de
feuilles-losanges pliees (2 triangles, V convexe vers l'exterieur) qui depassent : claires dessus (Foliage_C), moyennes
sur les flancs (Foliage_B), sombres dessous (Foliage_A), quelques feuilles teintees (Accent). ~2000 triangles par arbre,
du ciel visible entre les touffes. Pieces : Trunk, Foliage_A, Foliage_B, Foliage_C, Accent.
1 stud = 1 unite, pied en z=0 (racines a -0,4), Z haut (le GLB est exporte comme les lots existants).
"""
import json
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import nature_premium as NP  # noqa: E402
from nature_premium import Mdl, TAU, LDIR, tube, curve  # noqa: E402

OUT, PREV = NP.OUT, NP.PREV
Z = Vector((0, 0, 1))
ROLES = ("Trunk", "Foliage_A", "Foliage_B", "Foliage_C", "Accent")


# ------------------------------------------------------------------------------------------ feuilles
def rot_about(v, axis, ang):
    return Matrix.Rotation(ang, 3, axis) @ v


def leaf(m, rng, base, axis, L, Wd, fold, pn, bias=0.0, acc=0.0, hi=0.50, lo=-0.12, force=None):
    """Feuille losange pliee (2 triangles). pn = normale souhaitee (cote visible)."""
    axis = axis.normalized()
    pn = rot_about(pn, axis, rng.uniform(-0.55, 0.55))
    perp = axis.cross(pn)
    if perp.length < 1e-3:
        perp = axis.cross(Vector((1, 0.2, 0)))
    perp.normalize()
    nu = perp.cross(axis).normalized()
    if nu.dot(pn) < 0:
        nu = -nu
    tip = base + axis * L
    mid = base + axis * (L * 0.42)
    s1 = mid + perp * (Wd * 0.5) - nu * (fold * Wd)
    s2 = mid - perp * (Wd * 0.5) - nu * (fold * Wd)
    d = nu.dot(LDIR) + bias
    if force:
        role = force
    elif acc and d > -0.05 and rng.random() < acc:
        role = "Accent"
    else:
        role = "Foliage_C" if d > hi else ("Foliage_B" if d > lo else "Foliage_A")
    ref = mid - nu * 6
    m.tri(role, base, s1, tip, ref)
    m.tri(role, base, tip, s2, ref)


def fib(n, rng):
    ga = math.pi * (3 - 5 ** 0.5)
    ph = rng.random() * TAU
    out = []
    for i in range(n):
        z = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(max(0, 1 - z * z))
        out.append(Vector((r * math.cos(ph + ga * i), r * math.sin(ph + ga * i), z)))
    return out


def core(m, rng, c, rad, kind="ico"):
    NP.blob(m, rng, c, rad, kind, 0, 0.20, lambda n, z: "Foliage_A", yaw=rng.random() * TAU)


def tuft(m, rng, c, R, n, sp, flat=0.85, bias=0.0, kernel=0.58, upb=0.35, fruit=0):
    """Touffe : coeur sombre + couronne de feuilles qui depassent."""
    sx = sp.get("sx", 1.0)
    core(m, rng, c, (R * kernel * sx, R * kernel * sx, R * kernel * flat))
    pts = fib(n, rng)
    Lk, Wk, fk = sp["L"], sp["Wd"], sp["fold"]
    for u in pts:
        if u.z < -0.25 and rng.random() < 0.6:
            continue
        p = c + Vector((u.x * R * sx, u.y * R * sx, u.z * R * flat))
        axis = (u + Z * upb * (1.0 if u.z > -0.2 else 0.3) + Vector((rng.uniform(-.25, .25), rng.uniform(-.25, .25), rng.uniform(-.2, .2)))).normalized()
        L = R * Lk * rng.uniform(0.8, 1.25)
        Wd = L * Wk * rng.uniform(0.85, 1.15)
        base = p - axis * L * 0.50
        pn = (u + Z * 0.55).normalized()
        leaf(m, rng, base, axis, L, Wd, fk, pn, bias=bias + 0.18 * (u.z), acc=sp.get("acc", 0.05), hi=sp.get("hi", 0.50), lo=sp.get("lo", -0.12))
    for _ in range(fruit):
        u = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.8, 0.1))).normalized()
        NP.tetra(m, rng, c + Vector((u.x * R * sx * 0.8, u.y * R * sx * 0.8, u.z * R * flat * 0.8)), max(0.22, R * 0.07), "Accent")


def plate(m, rng, c, R, n, sp, bias=0.0, droop=0.30, ang=0.0):
    """Plateau horizontal (cedre, pin parasol) : disque de feuilles-aiguilles, bord tombant."""
    NP.blob(m, rng, c + Vector((0, 0, -R * 0.03)), (R * 0.50, R * 0.50, R * 0.11), "octa", 0, 0.16, lambda n_, z: "Foliage_A", yaw=rng.random() * TAU)
    ga = math.pi * (3 - 5 ** 0.5)
    ph = rng.random() * TAU
    for i in range(n):
        r = R * math.sqrt((i + 0.6) / (n + 0.4)) * rng.uniform(0.88, 1.0)
        th = ph + ga * i
        d = Vector((math.cos(th), math.sin(th), 0))
        rr = r / R
        p = c + d * r + Vector((0, 0, -droop * R * rr * rr * 0.55 + rng.uniform(-0.08, 0.12) * R * 0.3))
        axis = (d + Vector((0, 0, -0.10 - droop * rr * 0.9))).normalized()
        L = R * sp["L"] * rng.uniform(0.85, 1.2) * (0.7 + 0.3 * rr)
        Wd = L * sp["Wd"] * rng.uniform(0.85, 1.15)
        leaf(m, rng, p - axis * L * 0.3, axis, L, Wd, sp["fold"], (Z + d * 0.25).normalized(), bias=bias + 0.15 * rr, acc=sp.get("acc", 0.05),
             hi=sp.get("hi", 0.42), lo=sp.get("lo", -0.15))


def branch(m, rng, p0, p1, r0, r1, bend=0.0, sides=5, up=0.0):
    mid = p0.lerp(p1, 0.5) + Z * (up * (p1 - p0).length) + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * bend
    tube(m, "Trunk", [p0, mid, p1], [r0, (r0 + r1) / 2, r1], sides, twist=0.5)


def normalize(m, W, H, lo_s=0.85, hi_s=1.2):
    lo, hi = m.bbox()
    ex, ey, ez = hi.x - lo.x, hi.y - lo.y, hi.z
    sxy = max(lo_s, min(hi_s, W / max((ex + ey) / 2, 1e-3)))
    sz = max(lo_s, min(hi_s, H / max(ez, 1e-3)))
    cx, cy = (hi.x + lo.x) / 2, (hi.y + lo.y) / 2
    m.xform(lambda p: Vector(((p.x - cx) * sxy, (p.y - cy) * sxy, p.z * sz)))


# ------------------------------------------------------------------------------------------ especes
def orme(nm, H, W, rng, dens=1.0):
    m = Mdl(nm)
    sp = dict(L=0.62, Wd=0.52, fold=0.16, acc=0.05)
    fork = H * 0.34
    pts, rad = NP.trunk_build(m, rng, fork, H * 0.060, H * 0.042, 0.03, 1.9, 5, sides=8, bend=0.45, rings=5, root_reach=2.1)
    top = pts[-1]
    nA = 5
    a0 = rng.random() * TAU
    R1, R2 = W * 0.165, W * 0.150
    for i in range(nA):
        a = a0 + TAU * i / nA + rng.uniform(-0.18, 0.18)
        d = Vector((math.cos(a), math.sin(a), 0))
        reach = W * 0.30 * rng.uniform(0.9, 1.1)
        cA = top + d * reach + Z * (H * 0.62 - top.z + rng.uniform(-0.04, 0.04) * H)
        p1 = top + d * reach * 0.30 + Z * H * 0.17
        branch(m, rng, top, p1, H * 0.036, H * 0.030, 0.0)
        branch(m, rng, p1, cA - d * R1 * 0.2, H * 0.030, H * 0.016, 0.3, 4)
        tuft(m, rng, cA, R1 * rng.uniform(0.92, 1.08), int(34 * dens), sp, flat=0.85, bias=-0.10)
        a2 = a + TAU / (2 * nA)
        d2 = Vector((math.cos(a2), math.sin(a2), 0))
        cB = top + d2 * W * 0.17 + Z * (H * 0.835 - top.z + rng.uniform(-0.03, 0.03) * H)
        branch(m, rng, p1, cB - d2 * R2 * 0.2, H * 0.026, H * 0.012, 0.2, 4)
        tuft(m, rng, cB, R2 * rng.uniform(0.92, 1.08), int(32 * dens), sp, flat=0.85, bias=0.06)
    cT = Vector((0, 0, H - R2 * 0.95))
    branch(m, rng, top, cT, H * 0.030, H * 0.012, 0.4, 4)
    tuft(m, rng, cT, R2 * 0.95, int(30 * dens), sp, flat=0.8, bias=0.12)
    normalize(m, W, H)
    return m


def saule(nm, H, W, rng, dens=1.0):
    m = Mdl(nm)
    sp = dict(L=1.0, Wd=0.22, fold=0.10, acc=0.10, hi=0.35, lo=-0.20)
    h0 = H * 0.36
    pts, rad = NP.trunk_build(m, rng, h0, H * 0.115, H * 0.095, 0.05, 1.7, 6, sides=8, bend=0.9, rings=5, root_reach=1.8)
    top = pts[-1]
    NP.blob(m, rng, top + Z * H * 0.02, (H * 0.135, H * 0.135, H * 0.09), "ico", 1, 0.22, lambda n_, z: "Trunk", yaw=rng.random() * TAU)
    head = top + Z * H * 0.06
    nw = 11
    a0 = rng.random() * TAU
    Hw = H * 0.55
    Rw = W * 0.47
    for i in range(nw):
        a = a0 + TAU * i / nw + rng.uniform(-0.15, 0.15)
        d = Vector((math.cos(a), math.sin(a), 0))
        k = rng.uniform(0.75, 1.1)
        P = []
        for s in (0.0, 0.22, 0.45, 0.68, 0.88, 1.0):
            r = Rw * k * (s ** 0.85) + H * 0.03
            z = head.z + Hw * k * (s * (1.55 - 1.85 * s)) * 0.9
            P.append(head + d * r + Vector((0, 0, z - head.z)))
        tube(m, "Trunk", P, [H * 0.030, H * 0.024, H * 0.018, H * 0.013, H * 0.010, H * 0.008], 3, twist=0.5, cap_end=False)
        for j in range(2, 6):
            tg = (P[j] - P[j - 1]).normalized()
            for sgn in (-1, 1):
                perp = tg.cross(Z).normalized() * sgn
                ax = (tg * 0.4 + perp * 0.7 + Vector((0, 0, -0.9))).normalized()
                L = H * 0.115 * rng.uniform(0.85, 1.2)
                leaf(m, rng, P[j], ax, L, L * 0.20, 0.10, (d + perp * 0.3 + Z * 0.2).normalized(), bias=0.1, acc=0.12, hi=0.35, lo=-0.2)
        # rameaux tombants (feuilles pendantes en chaine)
        nstr = max(2, int(2.6 * dens))
        for q in range(nstr):
            off = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * H * 0.04
            pos = P[-1] + off
            for j in range(int(5 * dens) + 1):
                L = H * 0.13 * rng.uniform(0.85, 1.2)
                ax = Vector((d.x * 0.10 + rng.uniform(-.1, .1), d.y * 0.10 + rng.uniform(-.1, .1), -1)).normalized()
                leaf(m, rng, pos, ax, L, L * 0.20, 0.10, (d * 0.9 + Z * 0.2 + Vector((rng.uniform(-.4, .4), rng.uniform(-.4, .4), 0))).normalized(),
                     bias=0.0 - j * 0.04, acc=0.10, hi=0.35, lo=-0.2)
                pos = pos + ax * L * 0.72
    tuft(m, rng, head + Z * H * 0.17, H * 0.20, int(38 * dens), sp, flat=0.8, bias=0.05, upb=0.7)
    normalize(m, W, H)
    return m


def cedre(nm, H, W, rng, dens=1.0):
    m = Mdl(nm)
    sp = dict(L=0.60, Wd=0.30, fold=0.07, acc=0.04, hi=0.42, lo=-0.15)
    pts, rad = NP.trunk_build(m, rng, H * 0.93, H * 0.050, H * 0.014, 0.012, 1.9, 5, sides=8, bend=0.35, rings=6, root_reach=2.0)
    tiers = [(0.31, 5, 1.00), (0.46, 5, 0.94), (0.60, 4, 0.78), (0.74, 3, 0.58), (0.87, 2, 0.36)]
    for ti, (zf, cnt, rf) in enumerate(tiers):
        z = H * zf
        ph = rng.random() * TAU
        idx = min(range(len(pts)), key=lambda i: abs(pts[i].z - z))
        for j in range(cnt):
            a = ph + TAU * j / cnt + rng.uniform(-0.2, 0.2)
            d = Vector((math.cos(a), math.sin(a), 0))
            dist = W * 0.5 * rf * 0.60 * rng.uniform(0.9, 1.1)
            R = W * 0.5 * rf * 0.40 * rng.uniform(0.92, 1.08)
            base = Vector((pts[idx].x, pts[idx].y, z))
            c = base + d * dist + Z * rng.uniform(-0.01, 0.02) * H
            branch(m, rng, base, c - d * R * 0.3, H * 0.020, H * 0.010, 0.0, 4, up=0.06)
            plate(m, rng, c, R, int(32 * dens), sp, bias=-0.12 + 0.10 * ti)
    ctop = Vector((pts[-1].x, pts[-1].y, H * 0.945))
    plate(m, rng, ctop, W * 0.10, int(14 * dens), sp, bias=0.1, droop=0.2)
    NP.blob(m, rng, ctop + Z * H * 0.025, (H * 0.02, H * 0.02, H * 0.05), "octa", 0, 0.1, lambda n_, z: "Foliage_B")
    normalize(m, W, H)
    return m


def noisetier(nm, H, W, rng, dens=1.0):
    m = Mdl(nm)
    sp = dict(L=0.72, Wd=0.78, fold=0.12, acc=0.06, hi=0.46, lo=-0.12)
    NP.blob(m, rng, Vector((0, 0, 0.7)), (H * 0.075, H * 0.075, 1.5), "ico", 0, 0.22, lambda n_, z: "Trunk", yaw=rng.random() * TAU, zmin=-0.4)
    ns = 5
    a0 = rng.random() * TAU
    for i in range(ns):
        a = a0 + TAU * i / ns + rng.uniform(-0.2, 0.2)
        d = Vector((math.cos(a), math.sin(a), 0))
        k = rng.uniform(0.88, 1.08)
        P = [d * H * 0.035 + Vector((0, 0, -0.4)), d * H * 0.06 + Z * H * 0.22, d * W * 0.15 * k + Z * H * 0.50, d * W * 0.205 * k + Z * H * 0.72]
        tube(m, "Trunk", P, [H * 0.040, H * 0.034, H * 0.027, H * 0.018], 5, twist=0.45, cap_end=True)
        c1 = P[2] + d * W * 0.04 + Z * H * 0.08
        branch(m, rng, P[1], c1 - d * W * 0.05, H * 0.020, H * 0.012, 0.3, 4)
        tuft(m, rng, c1, W * 0.155 * rng.uniform(0.92, 1.08), int(30 * dens), sp, flat=0.85, bias=-0.10, fruit=1)
        c2 = P[3] + d * W * 0.03 + Z * H * 0.17
        tuft(m, rng, c2, W * 0.14 * rng.uniform(0.92, 1.08), int(28 * dens), sp, flat=0.85, bias=0.06)
    cT = Vector((0, 0, H * 0.90))
    branch(m, rng, Vector((0, 0, H * 0.30)), cT - Z * W * 0.05, H * 0.026, H * 0.012, 0.3, 4)
    tuft(m, rng, cT, W * 0.13, int(28 * dens), sp, flat=0.8, bias=0.12, fruit=2)
    normalize(m, W, H)
    return m


# ------------------------------------------------------------------------------------------ catalogue
# H, W en studs (moyennes des manifestes), palettes naturelles (sRGB) : tronc, A sombre, B moyen, C clair dessus, Accent tinte
SPECIES = {
    "orme": dict(fn=orme, H=29.5, W=31.0, tris=(1500, 2500),
                 pal=dict(Trunk=[92, 72, 56], Foliage_A=[34, 62, 34], Foliage_B=[70, 106, 44], Foliage_C=[122, 148, 58], Accent=[176, 160, 68])),
    "saule": dict(fn=saule, H=17.5, W=15.5, tris=(1500, 2500),
                  pal=dict(Trunk=[96, 82, 64], Foliage_A=[70, 96, 52], Foliage_B=[110, 136, 70], Foliage_C=[164, 180, 104], Accent=[206, 200, 140])),
    "cedre": dict(fn=cedre, H=28.5, W=31.0, tris=(1500, 2500),
                  pal=dict(Trunk=[104, 78, 60], Foliage_A=[30, 58, 52], Foliage_B=[54, 92, 78], Foliage_C=[102, 136, 106], Accent=[146, 142, 92])),
    "noisetier": dict(fn=noisetier, H=20.0, W=24.0, tris=(1500, 2500),
                      pal=dict(Trunk=[138, 110, 82], Foliage_A=[48, 80, 38], Foliage_B=[92, 126, 50], Foliage_C=[146, 166, 70], Accent=[200, 176, 88])),
}


def build(key, seed="01", dens=None):
    S = SPECIES[key]
    lo, hi = S["tris"]
    d = dens or 1.0
    for _ in range(5):
        m = S["fn"](f"Arbre_{key}_{seed}", S["H"], S["W"], random.Random(f"{key}{seed}"), d)
        n = m.count()
        if lo <= n <= hi:
            break
        tgt = (lo + hi) / 2
        d *= max(0.5, min(1.8, (tgt - 450) / max(n - 450, 1)))
    return m, S["pal"], d


# ------------------------------------------------------------------------------------------ rendu
def render_mat(name, rgb, foliage):
    mt = bpy.data.materials.get("R" + name) or bpy.data.materials.new("R" + name)
    mt.use_nodes = True
    nt = mt.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    pr = nt.nodes.new("ShaderNodeBsdfPrincipled")
    pr.inputs["Base Color"].default_value = (NP.lin(rgb[0]), NP.lin(rgb[1]), NP.lin(rgb[2]), 1)
    pr.inputs["Roughness"].default_value = 0.9
    if not foliage:
        nt.links.new(pr.outputs[0], out.inputs[0])
        return mt
    tr = nt.nodes.new("ShaderNodeBsdfTranslucent")
    tr.inputs["Color"].default_value = (NP.lin(rgb[0]) * 1.3, NP.lin(rgb[1]) * 1.4, NP.lin(rgb[2]) * 0.8, 1)
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.inputs[0].default_value = 0.45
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


def realize_fancy(m, pal, loc, parent):
    root = bpy.data.objects.new(parent, None)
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
        me.materials.append(render_mat(f"{m.name}_{role}", pal[role], role.startswith("Foliage") or role == "Accent"))
        ob = bpy.data.objects.new(role, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = root
    return root


def export_glb_model(m, pal, nom, path):
    """GLB : materiaux simples (Principled), un noeud Carte_<nom>."""
    NP.clear()
    r = NP.realize(m, pal, (0, 0, 0), "Carte_" + nom)
    NP.export_lot([r], path)


def backlight(sun, world_img=None):
    d = Vector((0.15, -0.92, -0.30)).normalized()
    sun.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sun.data.energy = 5.0
    sun.data.color = (1.0, 0.78, 0.55)
    w = bpy.context.scene.world
    nt = w.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], ramp.inputs[0])
    ramp.color_ramp.elements[0].position = 0.5
    ramp.color_ramp.elements[0].color = (1.0, 0.55, 0.22, 1)
    ramp.color_ramp.elements[1].position = 0.78
    ramp.color_ramp.elements[1].color = (0.35, 0.50, 0.85, 1)
    nt.links.new(ramp.outputs[0], bg.inputs[0])
    bg.inputs["Strength"].default_value = 1.1
    nt.links.new(bg.outputs[0], out.inputs[0])
    # disque solaire
    sd = (-d) * 700
    me = bpy.data.meshes.new("disque")
    me.from_pydata([(30 * math.cos(TAU * k / 16), 0, 30 * math.sin(TAU * k / 16)) for k in range(16)], [], [tuple(range(16))])
    mt = bpy.data.materials.new("disque")
    mt.use_nodes = True
    nt2 = mt.node_tree
    nt2.nodes.clear()
    o2 = nt2.nodes.new("ShaderNodeOutputMaterial")
    em = nt2.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (1.0, 0.82, 0.55, 1)
    em.inputs["Strength"].default_value = 40
    nt2.links.new(em.outputs[0], o2.inputs[0])
    me.materials.append(mt)
    ob = bpy.data.objects.new("disque", me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = sd
    ob.rotation_euler = (-sd).to_track_quat("-Y", "Z").to_euler()
    return ob


def pilot(key, seed="01"):
    NP.clear()
    m, pal, dens = build(key, seed)
    os.makedirs(PREV, exist_ok=True)
    lo, hi = m.bbox()
    realize_fancy(m, pal, (0, 0, 0), "Carte_" + m.name)
    W = max(hi.x - lo.x, hi.y - lo.y)
    NP.human(Vector((-W * 0.55 - 1, -W * 0.15, 0)))
    cam = NP.setup_scene((600, 560))
    sun = bpy.data.objects["soleil"]
    sun.data.energy = 3.4
    H = hi.z
    tgt = (0, 0, H * 0.45)
    d = max(W, H) * 1.7
    tmp = []
    views = [((0, -d, H * 0.5), tgt, 50), ((d * 0.72, -d * 0.72, H * 0.62), tgt, 50), ((-4, -(25 + W / 2), 6), (0, 0, H * 0.4), 28)]
    for i, (p, t, ln) in enumerate(views):
        f = os.path.join(PREV, f"_p{i}.png")
        NP.shoot(cam, p, t, ln, f)
        tmp.append(f)
    # contre-jour : camera face au soleil bas, un humain devant
    backlight(sun)
    f = os.path.join(PREV, "_p3.png")
    NP.shoot(cam, (3, -(25 + W / 2), 3.0), (0, 0, H * 0.45), 24, f)
    tmp.append(f)
    NP.stitch(tmp, os.path.join(PREV, f"plan1_{key}.png"), 2)
    for f in tmp:
        os.remove(f)
    # GLB
    os.makedirs(OUT, exist_ok=True)
    export_glb_model(m, pal, m.name, os.path.join(OUT, f"plan1_{key}.glb"))
    return m, dens


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--pilot" in a:
        for k in a[a.index("--pilot") + 1].split(","):
            m, dens = pilot(k)
            print("PILOT", k, m.count(), {r: len(t) for r, t in m.t.items()}, "dens", round(dens, 2))


if __name__ == "__main__":
    main()
