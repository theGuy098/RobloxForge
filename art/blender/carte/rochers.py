"""Formations rocheuses d'Orrevane : bibliotheque procedurale (Blender 5.3, bpy).

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/rochers.py -- --fast
    bash tools/blender_run.sh art/blender/carte/rochers.py -- --only pic_haut_80,rocher_gros_a --no-render
    bash tools/blender_run.sh art/blender/carte/rochers.py

Options : --only a,b  --no-render  --fast (detail reduit, rendu rapide)  --prev-out <png>  --cols N

Sortie : art/export/carte/rochers/<Nom>.glb + <Nom>_LOD1.glb + manifeste.json, art/preview/carte/rochers.png.
Pieces (une piece = un materiau uniforme, sans texture) : Rock (masse), RockB (autre ton),
et une surface couvrante selon la variante : Snow, Moss ou Sand.
1 unite = 1 stud, Z haut, base du modele a z = 0, centre en (0, 0).

Technique : lathe (anneaux superelliptiques) ou icosphere ou champ de hauteur, bruit mathutils multi-octaves,
strates (profil a ressauts + bandes continues), plans de coupe locaux (facettes, aretes cassees),
fissures en rainures, surface couvrante recopiee en peau sur les faces tournees vers le haut.
Graine par modele : random.Random("<nom>-<n>").
"""
import json
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
sys.path.insert(0, BLENDER_DIR)
from common import reset  # noqa: E402
from trees import Part, export_glb, instantiate  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "rochers")
PREVIEW = os.path.join(ART, "preview", "carte", "rochers.png")
TAU = math.tau
PART_TRI_LIMIT = 10000
MODEL_TRI_LIMIT = 20000

PAL = {
    "granit": ((128, 124, 118), (90, 87, 85)),
    "gris_froid": ((118, 124, 134), (78, 84, 96)),
    "calcaire": ((190, 180, 154), (146, 136, 116)),
    "gres_rouge": ((184, 98, 60), (128, 62, 42)),
    "gres_ocre": ((210, 152, 92), (164, 108, 64)),
    "basalte": ((74, 74, 82), (46, 46, 54)),
    "lande": ((146, 140, 128), (106, 102, 94)),
    "schiste": ((100, 104, 114), (68, 72, 82)),
}
COVER_RGB = {"Snow": (240, 245, 252), "Moss": (84, 124, 52), "Sand": (218, 194, 142)}

BIOME_SLUGS = set("""prairie_vallonnee bocage_agricole foret_feuillus foret_coniferes vallee_fluviale marais_tempere
lande_bruyere falaises_calcaires taiga toundra glacier hauts_pics_enneiges foret_givree fjords desert_dunes
desert_rocheux canyons_mesas savane steppe oasis salines jungle mangrove foret_bambous archipel_tropical
foret_nuages volcan_actif plaine_cendres champs_geothermiques plateau_foudroye foret_petrifiee cote_rocheuse
plages_dunes_cotieres recifs lacs_altitude grottes_cristallines gouffres_profonds foret_champignons bois_feerique
iles_flottantes terres_corrompues champ_bataille_ancien""".split())

# ----------------------------------------------------------------------------------------------
# Outils numeriques
# ----------------------------------------------------------------------------------------------


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def fbm3(p, seed, octaves=3):
    o = Vector((seed * 17.3 + 0.37, seed * 5.1 + 0.11, seed * 9.7 + 0.53))
    s = tot = 0.0
    a = f = 1.0
    for _ in range(octaves):
        s += a * noise.noise(p * f + o)
        tot += a
        a *= 0.5
        f *= 2.1
    return s / tot


def squircle(ax, ay, n=4.0):
    """Multiplicateur de rayon d'une section superelliptique de demi-axes ax, ay."""
    def f(th):
        c, s = abs(math.cos(th)), abs(math.sin(th))
        return 1.0 / (((c / ax) ** n + (s / ay) ** n) ** (1.0 / n) + 1e-9)
    return f


def lump_fn(rng, spec, shape):
    """Contreforts : 1 + sum a * |cos(k th / 2 + ph)|^sharp, attenue avec l'altitude relative t."""
    items = [(k, a, sh, rng.uniform(0, math.pi)) for k, a, sh in spec]

    def f(th, t):
        m = shape(th)
        for k, a, sh, ph in items:
            m *= 1.0 + a * (1 - 0.35 * t) * abs(math.cos(k * th * 0.5 + ph)) ** sh
        return m
    return f

# ----------------------------------------------------------------------------------------------
# Constructeurs de maillage de base
# ----------------------------------------------------------------------------------------------


def strip(bm, a, b):
    n = len(a)
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((a[k], a[j], b[j], b[k]))


def lathe(bm, rows, sides, ang, cap=(), cxy=None, apex=(0.0, 0.0)):
    """Surface de revolution : rows = [(z, r)], ang(th, z) multiplicateur de rayon, cap = [(fraction, dz)]."""
    cxy = cxy or (lambda z: (0.0, 0.0))
    rings, refs = [], []
    for z, r in rows:
        cx, cy = cxy(z)
        refs.append(Vector((cx, cy, z)))
        ring = []
        for k in range(sides):
            th = k / sides * TAU
            m = r * ang(th, z)
            ring.append(bm.verts.new((cx + math.cos(th) * m, cy + math.sin(th) * m, z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        strip(bm, a, b)
    zt, rt = rows[-1]
    cx, cy = cxy(zt)
    prev = rings[-1]
    for frac, dz in cap:
        if frac <= 0:
            top = bm.verts.new((cx + apex[0], cy + apex[1], zt + dz))
            for k in range(sides):
                bm.faces.new((prev[k], prev[(k + 1) % sides], top))
        else:
            ring = []
            for k in range(sides):
                th = k / sides * TAU
                m = rt * frac * ang(th, zt)
                ring.append(bm.verts.new((cx + math.cos(th) * m, cy + math.sin(th) * m, zt + dz)))
            strip(bm, prev, ring)
            prev = ring
    return refs


def triangulate(bm):
    bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")


def fix_winding(bm, refs):
    """Retourne toutes les faces si elles regardent majoritairement vers l'axe (refs)."""
    bm.normal_update()
    tot = 0.0
    for i, f in enumerate(bm.faces):
        if i % 2:
            continue
        c = f.calc_center_median()
        r = min(refs, key=lambda p: (p - c).length_squared)
        d = c - r
        if d.length > 1e-6:
            tot += f.normal.dot(d.normalized()) * f.calc_area()
    if tot < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])


def xform(bm, loc=(0, 0, 0), yaw=0.0, rot=None):
    m = Matrix.Translation(loc) @ Matrix.Rotation(yaw, 4, "Z")
    if rot is not None:
        m = m @ rot
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)


def ground(bm, z0=0.0):
    """Coupe plate au sol : sommets sous z0 ramenes a z0, faces entierement au sol supprimees."""
    for v in bm.verts:
        if v.co.z < z0:
            v.co.z = z0
    dead = [f for f in bm.faces if all(v.co.z <= z0 + 1e-4 for v in f.verts)]
    if dead:
        bmesh.ops.delete(bm, geom=dead, context="FACES")

# ----------------------------------------------------------------------------------------------
# Deformations : bruit, strates, facettes, fissures, gravures
# ----------------------------------------------------------------------------------------------


def fade(z, zf):
    return 1.0 if not zf else 1.0 - smooth(zf[0], zf[1], z)


def noise_disp(bm, seed, layers, S, rmask=None, cxy=None, zf=None):
    """layers : [(longueur d'onde relative a S, amplitude relative a S)] ; deplacement le long de la normale."""
    bm.normal_update()
    disp = []
    for v in bm.verts:
        d = 0.0
        for wl, am in layers:
            d += fbm3(v.co / (wl * S), seed + wl * 31, 2) * am * S
        if rmask:
            cx, cy = cxy(v.co.z) if cxy else (0.0, 0.0)
            d *= 0.12 + 0.88 * smooth(0.0, rmask, math.hypot(v.co.x - cx, v.co.y - cy))
        disp.append(d * fade(v.co.z, zf))
    for v, d in zip(bm.verts, disp):
        v.co += v.normal * d


def ledges(bm, h, amp, phase=0.0, sharp=0.7, zf=None):
    """Lits de roche continus : joints en retrait, bancs en relief, amplitude variable par banc."""
    bm.normal_update()
    out = []
    for v in bm.verts:
        n = v.normal
        w = math.sqrt(max(0.0, 1 - n.z * n.z))
        t = (v.co.z + phase) / h
        lay = math.floor(t)
        s = t - lay
        tri = 1 - abs(2 * s - 1)
        la = 0.35 + 0.65 * ((lay * 37) % 11) / 10
        out.append(n * (amp * la * (tri ** sharp - 0.5) * w * fade(v.co.z, zf)))
    for v, d in zip(bm.verts, out):
        v.co += d


def facets(bm, rng, count, fs, depth, local=True, tilt=0.4, zrange=None, zf=None):
    """Plans de coupe ancres sur la surface : facettes nettes et aretes cassees."""
    bm.normal_update()
    verts = list(bm.verts)
    cand = [v for v in verts if zrange is None or zrange[0] <= v.co.z <= zrange[1]] or verts
    for _ in range(count):
        v0 = rng.choice(cand)
        n = (v0.normal + Vector((rng.gauss(0, tilt), rng.gauss(0, tilt), rng.gauss(0, tilt)))).normalized()
        d = v0.co.dot(n) - depth * rng.uniform(0.5, 1.5)
        rf = fs * rng.uniform(0.9, 1.8)
        c0 = v0.co.copy()
        for v in verts:
            s = v.co.dot(n) - d
            if s <= 0:
                continue
            if local:
                dist = (v.co - c0).length
                if dist >= rf:
                    continue
                s *= 1.0 - smooth(0.6, 1.0, dist / rf)
            v.co -= n * (s * fade(v.co.z, zf))


def fissures(bm, rng, count, length, width, depth, vertical=False, zrange=None):
    """Rainures etroites et irregulieres (fissures) sur la surface."""
    bm.normal_update()
    verts = list(bm.verts)
    cand = [v for v in verts if zrange is None or zrange[0] <= v.co.z <= zrange[1]] or verts
    seed = rng.random() * 40
    for _ in range(count):
        v0 = rng.choice(cand)
        n0 = v0.normal.copy()
        if vertical:
            t = Vector((0, 0, 1)) - n0 * n0.z
            if t.length < 0.2:
                t = n0.orthogonal()
        else:
            t = n0.cross(Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))))
        t = t.normalized()
        m = n0.cross(t).normalized()
        c0 = v0.co.copy()
        wig = width * rng.uniform(0.6, 1.4)
        k = rng.uniform(0.15, 0.4) / max(width, 1e-3)
        moves = []
        for v in verts:
            q = v.co - c0
            along = q.dot(t)
            if abs(along) > length or abs(q.dot(n0)) > length * 0.45:
                continue
            across = q.dot(m) - wig * math.sin(along * k * 0.5)
            w = width * (0.55 + 0.45 * noise.noise(Vector((along * 0.11 + seed, across * 0.1, 3.1))))
            a = abs(across)
            if a < w:
                f = (1 - a / w) * (1 - abs(along) / length) ** 0.6
                moves.append((v, v.normal * (depth * f)))
        for v, dv in moves:
            v.co -= dv


def engrave(bm, strokes, facing=Vector((0, -1, 0)), cos_min=0.35):
    """Gravures : bandes en creux sur la face tournee vers `facing`.
    strokes : ('h', z0, demi-largeur, profondeur, (x0, x1)) ou ('v', x0, demi-largeur, profondeur, (z0, z1))."""
    bm.normal_update()
    for v in bm.verts:
        if v.normal.dot(facing) < cos_min:
            continue
        dep = 0.0
        for kind, c, hw, dp, (a, b) in strokes:
            if kind == "h" and abs(v.co.z - c) < hw and a <= v.co.x <= b:
                dep = max(dep, dp * (1 - abs(v.co.z - c) / hw))
            elif kind == "v" and abs(v.co.x - c) < hw and a <= v.co.z <= b:
                dep = max(dep, dp * (1 - abs(v.co.x - c) / hw))
        if dep:
            v.co -= v.normal * dep

# ----------------------------------------------------------------------------------------------
# Assemblage en pieces (Rock / RockB / surface couvrante)
# ----------------------------------------------------------------------------------------------


def band_key(b, c, seed):
    if b["mode"] == "noise":
        v = noise.noise(c * b["f"] + Vector((seed, seed * 0.5, seed * 1.7)))
        return "RockB" if v > b["thr"] else "Rock"
    i = math.floor((c.z + b.get("sx", 0.0) * c.x + b.get("sy", 0.0) * c.y + b.get("ph", 0.0)) / b["h"])
    if b["mode"] == "parity":
        return "RockB" if i % 2 else "Rock"
    return "RockB" if ((i * 2654435761) >> 7) % 100 < b["frac"] * 100 else "Rock"  # hash


class Asm:
    def __init__(self, pal_name, cover, seed):
        a, b = PAL[pal_name]
        self.parts = {"Rock": Part("Rock", a), "RockB": Part("RockB", b)}
        self.cover = cover
        if cover:
            self.parts[cover] = Part(cover, COVER_RGB[cover])
        self.seed = seed % 97

    def add(self, bm, band=None, cover=None, key=None):
        triangulate(bm)
        bm.normal_update()
        P = self.parts
        s = self.seed
        for f in bm.faces:
            c = f.calc_center_median()
            k = key or (band_key(band, c, s) if band else "Rock")
            P[k].poly([v.co.copy() for v in f.verts])
            if cover and self.cover:
                thr = cover["nz"] + cover.get("nzv", 0.2) * noise.noise(c * cover.get("f", 0.06) + Vector((s, 2.3, s * 0.4)))
                zmin = cover.get("zmin", -1e9) + cover.get("zv", 0.0) * noise.noise(c * 0.05 + Vector((1.7, s, 4.1)))
                if f.normal.z > thr and c.z >= zmin:
                    off = cover["off"]
                    P[self.cover].poly([v.co + v.normal * off for v in f.verts])


def weld(parts):
    for p in parts.values():
        if not p.empty():
            bmesh.ops.remove_doubles(p.bm, verts=p.bm.verts[:], dist=1e-4)
            p.bm.faces.ensure_lookup_table()

# ----------------------------------------------------------------------------------------------
# Petits blocs et rochers
# ----------------------------------------------------------------------------------------------


def boulder_bm(rng, dim, sub=3, lump=0.22, cut=0.45, facet=14, strata=None, fissure=0, split=False, vertical_fiss=False, ribs=0):
    """Bloc facete : icosphere + bruit + base plate + strates + plans de coupe + fissures."""
    sx, sy, sz = dim
    S = max(sx, sy, sz)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    fix_winding(bm, [Vector((0, 0, 0))])
    seed = rng.random() * 100
    for v in bm.verts:
        d = v.co.copy()
        k = 1 + lump * fbm3(d * 1.3, seed, 3) + 0.05 * fbm3(d * 5.0, seed + 7, 2)
        v.co = Vector((d.x * sx * k, d.y * sy * k, d.z * sz * k))
    zc = -sz * cut
    for v in bm.verts:
        v.co.z = max(v.co.z, zc) - zc
    top = max(v.co.z for v in bm.verts)
    if strata:
        ledges(bm, strata[0], strata[1], phase=rng.uniform(0, strata[0]))
    if facet:
        facets(bm, rng, facet, fs=S * 0.5, depth=S * 0.07, local=False, tilt=0.2, zrange=(top * 0.15, 1e9))
    if ribs:  # veines et nervures en relief
        fissures(bm, rng, ribs, S * 0.9, S * 0.045, -S * 0.035, zrange=(top * 0.15, 1e9))
    if sub >= 3:  # micro-relief des faces : evite les facettes lisses
        noise_disp(bm, seed + 5, [(0.16, 0.012), (0.06, 0.006)], S)
    if split:
        fissures(bm, rng, 1, S * 1.3, S * 0.05, S * 0.12, zrange=(top * 0.15, 1e9))
    if fissure:
        fissures(bm, rng, fissure, S * 0.7, S * 0.03, S * 0.07, vertical=vertical_fiss, zrange=(top * 0.15, 1e9))
    ground(bm)
    return bm


def rock_chunk(rng, size, squash=0.7):
    """Petit eclat a facettes (80 a 320 triangles) pour talus et pieds de reliefs."""
    return boulder_bm(rng, (size * rng.uniform(0.8, 1.2), size * rng.uniform(0.8, 1.2), size * squash * rng.uniform(0.8, 1.2)),
                      sub=2 if size >= 1.5 else 1, lump=0.3, cut=0.4, facet=5, ribs=1 if size > 3 else 0)


def scatter(rng, asm, n, ex, ey, size, cover=None, lo=0.3, jitter=0.25):
    """Eclats autour d'une base elliptique de demi-axes ex, ey."""
    for _ in range(n):
        a = rng.uniform(0, TAU)
        r = rng.uniform(0.96, 1.0 + jitter)
        s = size * (lo + (1 - lo) * rng.random() ** 1.6)
        bm = rock_chunk(rng, s)
        c = None
        if cover:
            c = dict(cover, zmin=-1e9, off=max(0.12, s * 0.06))
        xform(bm, (math.cos(a) * ex * r, math.sin(a) * ey * r, -s * 0.05), yaw=rng.uniform(0, TAU))
        asm.add(bm, cover=c, key="RockB" if rng.random() < 0.25 else "Rock")

# ----------------------------------------------------------------------------------------------
# Profils de tours (rayon relatif en fonction de t = z / H)
# ----------------------------------------------------------------------------------------------


def prof_cone(t, p):
    return max(0.07, (1 - t) ** p.get("pw", 1.1) * (1 + p.get("skirt", 0.5) * math.exp(-t * 7)))


def prof_mesa(t, p):
    r = 1 - p.get("taper", 0.06) * t
    ft, fl = p.get("talus", 0.22), p.get("flare", 0.35)
    if t < ft:
        r *= 1 + fl * (1 - t / ft) ** 2
    tiers = p.get("tiers", 1)
    if tiers > 1:
        r *= 1 - p.get("tier_step", 0.2) * min(int(t * tiers), tiers - 1)
    return r


def prof_piton(t, p):
    neck = p.get("neck", 0.38)
    r = neck + (1 - neck) * math.exp(-t * 8)
    r *= 1 + p.get("cap", 0.55) * smooth(0.70, 0.84, t)
    if t > 0.96:
        r *= 0.93
    return r


def prof_mush(t, p):
    stem = p.get("stem", 0.28)
    r = stem * (1 + 0.9 * math.exp(-t * 9))
    c0 = p.get("cap0", 0.5)
    u = smooth(c0, c0 + 0.2, t)
    r = r + (1.0 - r) * u ** 1.6
    if t > 0.9:
        r *= 0.3 + 0.7 * math.sqrt(max(0.0, 1 - ((t - 0.9) / 0.1) ** 2))
    return max(r, 0.12)


def prof_stele(t, p):
    r = 1 - p.get("taper", 0.2) * t
    if t > 0.92:
        r *= math.sqrt(max(0.0, 1 - 0.85 * ((t - 0.92) / 0.08) ** 2))
    return max(r, 0.2)


def prof_slab(t, p):
    r = 1.0 - 0.05 * t
    if t > 0.85:
        r *= 1 - 0.2 * ((t - 0.85) / 0.15) ** 2
    if t < 0.12:
        r *= 1 + 0.08 * (1 - t / 0.12)
    return r


PROFILES = {"cone": prof_cone, "mesa": prof_mesa, "piton": prof_piton, "mushroom": prof_mush, "stele": prof_stele, "slab": prof_slab}


def layered_rows(H, layers, rfn, ledge, rng, jitter=0.5, srows=(0.04, 0.5, 0.96)):
    """Lignes (z, r) a ressauts : chaque banc s'amincit vers le haut, puis ressaute vers l'exterieur."""
    h = H / layers
    rows = [(0.0, rfn(0.0))]
    for lay in range(layers):
        off = ledge * rng.uniform(1 - jitter, 1 + jitter)
        for s in srows:
            z = (lay + s) * h
            rows.append((z, rfn(z / H) * (1 - off * s)))
    rows.append((H, rfn(1.0) * (1 - ledge * 0.5)))
    return rows

# ----------------------------------------------------------------------------------------------
# Tour generique : pics, aiguilles, falaises, mesas, pitons, menhirs, champignons, dalles
# ----------------------------------------------------------------------------------------------


def tower_bm(rng, p, q):
    H, R = p["H"], p["R"]
    S = p.get("S", max(H, 2 * R))
    sides = max(12, int(p.get("sides", 40) * q))
    layers = max(3, round(p.get("layers", 10) * (0.5 + 0.5 * q)))
    prof = PROFILES[p.get("prof", "cone")]
    rows = layered_rows(H, layers, lambda t: R * prof(t, p), p.get("ledge", 0.02), rng, srows=p.get("srows", (0.04, 0.5, 0.96)))
    ang = lump_fn(rng, p.get("lumps", []), squircle(p.get("ax", 1.0), p.get("ay", 1.0), p.get("n", 2.0)))
    lean = p.get("lean", (0.0, 0.0))
    cxy = lambda z: (lean[0] * (z / H) ** 1.6, lean[1] * (z / H) ** 1.6)  # noqa: E731
    angz = lambda th, z: ang(th, z / H)  # noqa: E731
    top = p.get("top", "flat")
    if top == "apex":
        cap, apex = [(0.0, H * 0.012)], (lean[0] * 0.05, lean[1] * 0.05)
    elif top == "dome":
        cap, apex = [(0.55, H * 0.012), (0.25, H * 0.02), (0.0, H * 0.024)], (0.0, 0.0)
    else:
        dz = p.get("capdz", 0.0)
        cap, apex = [(0.72, dz * 0.4), (0.42, dz * 0.8), (0.0, dz)], (0.0, 0.0)
    bm = bmesh.new()
    refs = lathe(bm, rows, sides, angz, cap, cxy, apex)
    triangulate(bm)
    fix_winding(bm, refs)
    slant = p.get("slant")
    if slant:  # sommet biseaute : cisaillement du haut
        for v in bm.verts:
            v.co.z += slant * v.co.x * smooth(0.7, 1.0, v.co.z / H)
    seed = rng.random() * 100
    zf = (0.55 * H, 0.92 * H) if top == "apex" else None
    noise_disp(bm, seed, p.get("nz", [(0.5, 0.035), (0.18, 0.015), (0.07, 0.006)]), S, p.get("rmask"), cxy, zf)
    if p.get("ledges2"):
        ledges(bm, H / layers * p.get("lh", 1.0), p["ledges2"] * S, zf=zf)
    fac = p.get("fac")
    if fac:
        facets(bm, rng, fac[0], fs=fac[1] * S, depth=fac[2] * S, local=fac[3] if len(fac) > 3 else True, tilt=p.get("ftilt", 0.4), zf=zf)
    fis = p.get("fis")
    if fis:
        fissures(bm, rng, fis[0], fis[1] * S, fis[2] * S, fis[3] * S, vertical=fis[4] if len(fis) > 4 else False, zrange=(0, 0.7 * H) if top == "apex" else None)
    if p.get("engrave"):
        engrave(bm, p["engrave"](H, R))
    if top == "apex":  # rayon minimum et maximum aux pointes : pas de rubans
        amax = 1.0
        for _k, a, _sh in p.get("lumps", []):
            amax *= 1 + a
        for v in bm.verts:
            t = v.co.z / H
            if t < 0.5:
                continue
            cx, cy = cxy(v.co.z)
            dx, dy = v.co.x - cx, v.co.y - cy
            d = math.hypot(dx, dy)
            rn = R * prof(min(t, 1.0), p)
            lo, hi = 0.6 * rn, 1.2 * rn * amax + 0.01 * R
            if d < 1e-6:
                continue
            k = max(lo, min(hi, d)) / d
            v.co.x, v.co.y = cx + dx * k, cy + dy * k
    rot = p.get("rot")
    if rot:
        bmesh.ops.transform(bm, matrix=Matrix.Rotation(math.radians(rot[0]), 4, "Y") @ Matrix.Rotation(math.radians(rot[1]), 4, "X"), verts=bm.verts)
        mz = min(v.co.z for v in bm.verts)
        for v in bm.verts:
            v.co.z += -mz - p.get("sink", 0.0)
    if p.get("ground", True):
        ground(bm)
    return bm


def build_tower(rng, asm, p, q):
    bm = tower_bm(rng, p, q)
    xform(bm, p.get("at", (0, 0, 0)), p.get("yaw", 0.0))
    asm.add(bm, band=p.get("band"), cover=p.get("cover"))
    H = p["H"]
    prof = PROFILES[p.get("prof", "cone")]
    for sat in p.get("sats", []):
        t = sat["t"]
        rm = p["R"] * prof(t, p) * 0.75
        sp = dict(p, H=H * sat["h"], R=min(p["R"] * sat["r"], rm * 0.4), ground=False, sats=[], scat=None, lean=sat.get("lean", (0, 0)),
                  sides=int(p.get("sides", 40) * 0.7), layers=max(5, int(p.get("layers", 10) * 0.7)), S=H * sat["h"])
        sp.pop("at", None)
        b2 = tower_bm(rng, sp, q)
        a = sat["az"]
        xform(b2, (math.cos(a) * rm * 0.6, math.sin(a) * rm * 0.6, H * t), yaw=rng.uniform(0, TAU))
        asm.add(b2, band=p.get("band"), cover=p.get("cover"))
    tal = p.get("scat")
    if tal:
        R = p["R"]
        scatter(rng, asm, tal["n"], R * p.get("ax", 1.0) * tal.get("kx", 1.0), R * p.get("ay", 1.0) * tal.get("ky", 1.0), tal["size"],
                cover=p.get("cover") if tal.get("cov") else None)

# ----------------------------------------------------------------------------------------------
# Aretes (champ de hauteur)
# ----------------------------------------------------------------------------------------------


def build_ridge(rng, asm, p, q):
    W, D = p["W"], p["D"]
    nx, ny = max(24, int(p.get("nx", 70) * q)), max(12, int(p.get("ny", 30) * q))
    seed = rng.random() * 50
    ph = rng.uniform(0, TAU)
    peaks = p["peaks"]
    base = p["base"]
    hs = p["hs"]

    def crest(x):
        xr = x / (W / 2)
        h = base * (0.75 + 0.25 * noise.noise(Vector((x * 0.04, seed, 0))))
        for pk, hh, wr in peaks:
            d = abs(xr - pk) / wr
            if d < 1:
                h = max(h, hh * (1 - d) ** p.get("sharp", 0.85))
        return h * (1 - smooth(0.78, 1.0, abs(xr)))

    bm = bmesh.new()
    grid = []
    for j in range(ny + 1):
        row = []
        y = -D / 2 + D * j / ny
        for i in range(nx + 1):
            x = -W / 2 + W * i / nx
            yc = D * 0.09 * math.sin(x * 0.045 + ph) + D * 0.04 * math.sin(x * 0.11 + ph * 2)
            hw = D * 0.5 * (0.5 + 0.22 * math.sin(x * 0.035 + ph * 1.7)) * p.get("wid", 1.0)
            a = (y - yc) / hw
            z = crest(x) * max(0.0, 1 - abs(a)) ** p.get("prof", 1.25)
            z += fbm3(Vector((x, y, 0)) / (D * 0.35), seed, 3) * p.get("rough", 0.07) * max(z, 0) ** 0.8 * 3
            if z > 0:
                fl, fr = divmod(z, hs)
                z = z * 0.45 + (fl + (fr / hs) ** 3) * hs * 0.55
            row.append(bm.verts.new((x, y, max(z, 0.0))))
        grid.append(row)
    for j in range(ny):
        for i in range(nx):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    triangulate(bm)
    S = max(W, D, max(h for _, h, _ in peaks) * 2)
    fac = p["fac"]
    facets(bm, rng, fac[0], fs=fac[1] * S, depth=fac[2] * S, local=True)
    fis = p["fis"]
    fissures(bm, rng, fis[0], fis[1] * S, fis[2] * S, fis[3] * S)
    ground(bm)
    asm.add(bm, band=p.get("band"), cover=p.get("cover"))
    if p.get("scat"):
        scatter(rng, asm, p["scat"]["n"], W * 0.32, D * 0.2, p["scat"]["size"])

# ----------------------------------------------------------------------------------------------
# Arches naturelles (balayage d'une section le long d'un demi-ellipse)
# ----------------------------------------------------------------------------------------------


def build_arch(rng, asm, p, q):
    A, Hh = p["span"] / 2, p["h"]
    n = max(32, int(p.get("rows", 80) * q))
    m = max(10, int(p.get("m", 14) * (0.5 + 0.5 * q)))
    ex = 2.0 / p.get("sect", 2.6)
    seed = rng.random() * 50
    bm = bmesh.new()
    rings, refs = [], []
    for i in range(n + 1):
        u = math.pi * i / n
        P = Vector((-A * math.cos(u), 0, Hh * math.sin(u)))
        T = Vector((A * math.sin(u), 0, Hh * math.cos(u))).normalized()
        e2 = Vector((0, 1, 0))
        e1 = e2.cross(T)
        c2 = math.cos(u) ** 2
        side = 1.0 + p.get("asym", 0.2) * math.cos(u)
        a = (p["tc"] + (p["tf"] - p["tc"]) * c2) * side * (1 + 0.1 * noise.noise(Vector((u * 2.2, seed, 1.0))))
        b = (p["bc"] + (p["bf"] - p["bc"]) * c2) * (1 + 0.1 * noise.noise(Vector((u * 2.9, seed, 5.0))))
        ring = []
        for k in range(m):
            th = k / m * TAU
            cs, sn = math.cos(th), math.sin(th)
            sc = math.copysign(abs(cs) ** ex, cs)
            ss = math.copysign(abs(sn) ** ex, sn)
            ring.append(bm.verts.new(P + e1 * a * sc + e2 * b * ss))
        rings.append(ring)
        refs.append(P)
    S = max(2 * A, Hh)
    # voussoirs : l'arche est un assemblage de blocs separes (piedroits, claveaux, cle), legerement desaxes
    pos = [[v.co.copy() for v in ring] for ring in rings]
    bm.free()
    nseg = p.get("seg", 7)
    cuts = [round(n * i / nseg) for i in range(nseg + 1)]
    for si in range(nseg):
        i0, i1 = cuts[si], cuts[si + 1]
        sb = bmesh.new()
        srings = [[sb.verts.new(c) for c in pos[i]] for i in range(i0, i1 + 1)]
        for r0, r1 in zip(srings, srings[1:]):
            strip(sb, r0, r1)
        triangulate(sb)
        fix_winding(sb, refs[i0:i1 + 1])
        for ri, end in ((0, -1), (len(srings) - 1, 1)):
            if (si == 0 and end < 0) or (si == nseg - 1 and end > 0):
                continue
            ring = srings[ri]
            c = sum((v.co for v in ring), Vector()) / len(ring)
            axis = (refs[i1] - refs[i0]).normalized() * end
            tip = sb.verts.new(c + axis * 0.04 * S)
            for k in range(len(ring)):
                j = (k + 1) % len(ring)
                fv = (ring[k], ring[j], tip)
                nrm = (fv[1].co - fv[0].co).cross(fv[2].co - fv[0].co)
                sb.faces.new(fv if nrm.dot(axis) > 0 else tuple(reversed(fv)))
        sc = sum((v.co for v in sb.verts), Vector()) / len(sb.verts)
        sb.normal_update()
        sd = seed + si * 3.7
        noise_disp(sb, sd, [(0.5, 0.03), (0.16, 0.014), (0.06, 0.005)], S)
        ledges(sb, p["strata"], p["strata"] * 0.45)
        fac = p["fac"]
        facets(sb, rng, max(4, fac[0] // 2), fs=fac[1] * S, depth=fac[2] * S, local=True)
        fissures(sb, rng, max(1, p["fis"] // 2), S * 0.25, S * 0.012, S * 0.02, vertical=True)
        jit = Vector((rng.gauss(0, 0.004), rng.gauss(0, 0.006), rng.gauss(0, 0.004))) * S
        rotm = Matrix.Rotation(rng.gauss(0, 0.025), 4, rng.choice("XYZ"))
        for v in sb.verts:
            v.co = sc + rotm @ (v.co - sc) + jit
        ground(sb)
        asm.add(sb, band=p.get("band"), key=("RockB" if si % 3 == 1 else None), cover=p.get("cover"))
    # masses de pied
    for sgn in (-1, 1):
        fp = dict(H=Hh * 0.3, R=p["tf"] * 1.15, ax=1.0, ay=p["bf"] / p["tf"] * 0.8, n=3.0, prof="mesa", taper=0.3, talus=0.25, flare=0.12,
                  layers=6, sides=24, ledge=0.03, lumps=[(3, 0.15, 2)], fac=(8, 0.25, 0.05), fis=(2, 0.4, 0.03, 0.04), S=Hh)
        b2 = tower_bm(rng, fp, q)
        xform(b2, (sgn * A, 0, 0), yaw=rng.uniform(0, TAU))
        asm.add(b2, band=p.get("band"), cover=p.get("cover"))
    scatter(rng, asm, p.get("chips", 8), A * 1.1, p["bf"] * 1.6, Hh * 0.09)

# ----------------------------------------------------------------------------------------------
# Eboulis, rochers isoles, basalte
# ----------------------------------------------------------------------------------------------


def build_scree(rng, asm, p, q):
    n = p["n"]
    blocks = []
    sizes = sorted((p["smax"] * (0.15 + 0.85 * rng.random() ** 1.9) for _ in range(n)), reverse=True)
    for i, s in enumerate(sizes):
        if blocks and i >= 2 and rng.random() < p.get("stack", 0.35):
            par = rng.choice(blocks[:max(2, len(blocks) // 2)])
            x = par[0] + rng.gauss(0, par[3] * 0.35)
            y = par[1] + rng.gauss(0, par[3] * 0.35)
            z = par[2] * 0.62
        else:
            x, y, z = rng.gauss(0, p["sx"]), rng.gauss(0, p["sy"]), -s * 0.08
        dim = (s * rng.uniform(0.85, 1.25), s * rng.uniform(0.7, 1.05), s * rng.uniform(0.5, 0.85))
        sub = 3 if s > 7 else (2 if s > 3 else 1)
        sub = max(1, sub - (1 if q < 0.7 else 0))
        bm = boulder_bm(rng, dim, sub=sub, lump=0.25, cut=0.4, facet=7 + sub * 2, strata=(dim[2] * 0.55, dim[2] * 0.08) if s > 5 else None,
                        fissure=1 if s > 7 else 0)
        top = max(v.co.z for v in bm.verts)
        xform(bm, (x, y, z), yaw=rng.uniform(0, TAU))
        c = None
        if p.get("cover"):
            c = dict(p["cover"], off=max(0.1, s * 0.05), zmin=-1e9)
        asm.add(bm, cover=c, key="RockB" if rng.random() < p.get("tone_b", 0.3) else "Rock")
        blocks.append((x, y, z + top, s))


def build_boulder(rng, asm, p, q):
    sub = max(2, p.get("sub", 3) - (1 if q < 0.7 else 0))
    bm = boulder_bm(rng, p["dim"], sub=sub, lump=p.get("lump", 0.22), cut=p.get("cut", 0.45), facet=p.get("facet", 14),
                    strata=p.get("strata"), fissure=p.get("fissure", 0), split=p.get("split", False), ribs=p.get("ribs", 0))
    xform(bm, yaw=rng.uniform(0, TAU))
    asm.add(bm, band=p.get("band"), cover=p.get("cover"))
    if p.get("chips"):
        S = max(p["dim"])
        scatter(rng, asm, p["chips"], p["dim"][0], p["dim"][1], S * 0.18, cover=p.get("cover"))


def hex_column(rng, R, h, tilt, joint_h, jag=0.15):
    """Prisme hexagonal a joints horizontaux et sommet biseaute / ebreche."""
    bm = bmesh.new()
    n = max(2, int(h / joint_h))
    off = rng.uniform(0, 1)
    rings, refs = [], []
    for i in range(n + 1):
        z = h * i / n
        rr = R * (1.0 - 0.045 * (i % 2) * (1 if 0 < i < n else 0) + rng.uniform(-0.01, 0.01))
        ring = []
        for k in range(6):
            th = math.radians(30 + 60 * k) + off * 0.0
            zz = z
            if i == n:
                zz = z + tilt[0] * R * math.cos(th) + tilt[1] * R * math.sin(th) + rng.uniform(-jag, jag) * R
            ring.append(bm.verts.new((math.cos(th) * rr, math.sin(th) * rr, zz)))
        rings.append(ring)
        refs.append(Vector((0, 0, z)))
    for a, b in zip(rings, rings[1:]):
        strip(bm, a, b)
    top = bm.verts.new((0, 0, h + rng.uniform(-jag, jag) * R * 0.6 + tilt[0] * 0.0))
    for k in range(6):
        bm.faces.new((rings[-1][k], rings[-1][(k + 1) % 6], top))
    triangulate(bm)
    fix_winding(bm, refs)
    return bm


def build_basalt(rng, asm, p, q):
    R = p["R"]
    step = R * math.sqrt(3)
    Rc = p["rc"]
    seed = rng.random() * 30
    cols = []
    span = int(Rc / step) + 2
    for j in range(-span, span + 1):
        for i in range(-span, span + 1):
            x, y = step * (i + j / 2), step * math.sqrt(3) / 2 * j
            d = math.hypot(x, y)
            ang = math.atan2(y, x)
            lim = Rc * (0.8 + 0.3 * noise.noise(Vector((math.cos(ang) * 1.3 + seed, math.sin(ang) * 1.3, 0.5))))
            if d <= lim:
                cols.append((x, y, d / max(lim, 1e-6)))
    for x, y, d in cols:
        h = p["H"] * ((1 - p.get("fall", 0.7) * d ** 1.5) * rng.uniform(0.7, 1.12) + 0.06)
        h = max(h, R * 1.2)
        tilt = (rng.gauss(0, 0.22), rng.gauss(0, 0.22))
        bm = hex_column(rng, R * p.get("fill", 0.97), h, tilt, R * p.get("joint", 1.5))
        xform(bm, (x + rng.uniform(-0.03, 0.03) * R, y + rng.uniform(-0.03, 0.03) * R, 0), yaw=rng.uniform(-0.06, 0.06))
        asm.add(bm, cover=p.get("cover"), key="RockB" if rng.random() < p.get("tone_b", 0.25) else "Rock")
    for _ in range(p.get("fallen", 3)):
        L = rng.uniform(0.35, 0.8) * p["H"]
        bm = hex_column(rng, R * 0.95, L, (0.1, 0.1), R * 1.5)
        a = rng.uniform(0, TAU)
        r = Rc * rng.uniform(1.05, 1.45)
        xform(bm, (math.cos(a) * r, math.sin(a) * r, R * 0.8), yaw=rng.uniform(0, TAU), rot=Matrix.Rotation(math.radians(rng.uniform(78, 90)), 4, "Y"))
        ground(bm, 0.0)
        asm.add(bm, key="RockB" if rng.random() < 0.4 else "Rock")
    scatter(rng, asm, p.get("chips", 6), Rc * 0.95, Rc * 0.95, R * 1.1, jitter=0.45)

# ----------------------------------------------------------------------------------------------
# Constructions composees (plusieurs tours)
# ----------------------------------------------------------------------------------------------


def build_multi(rng, asm, p, q):
    for sub in p["parts"]:
        build_tower(rng, asm, dict(p["common"], **sub), q)


def build_dolmen(rng, asm, p, q):
    c = p["common"]
    for sx in (-1, 1):
        build_tower(rng, asm, dict(c, at=(sx * p["gap"], rng.uniform(-0.4, 0.4), 0), yaw=rng.uniform(-0.3, 0.3)), q)
    cap = dict(p["cap"], ground=False)
    bm = tower_bm(rng, cap, q)
    xform(bm, (0, 0, c["H"] * 0.93), yaw=0.05, rot=Matrix.Rotation(math.radians(p.get("cap_tilt", 4)), 4, "Y"))
    asm.add(bm, band=c.get("band"), cover=c.get("cover"))


def build_slabs(rng, asm, p, q):
    z = 0.0
    for i, sp in enumerate(p["slabs"]):
        sp = dict(p["common"], **sp)
        sp["ground"] = (i == 0)
        bm = tower_bm(rng, sp, q)
        xform(bm, (sp.get("dx", 0), sp.get("dy", 0), z - (0.2 if i else 0)), yaw=sp.get("yaw", 0.0))
        asm.add(bm, band=sp.get("band"), cover=sp.get("cover") if i == len(p["slabs"]) - 1 else None)
        z += sp["H"] * 0.92
    scatter(rng, asm, p.get("chips", 5), p["common"]["R"], p["common"]["R"] * p["common"].get("ay", 1) * 0.8, 1.6)


BUILDERS = {"tower": build_tower, "ridge": build_ridge, "arch": build_arch, "scree": build_scree, "boulder": build_boulder,
            "basalt": build_basalt, "multi": build_multi, "dolmen": build_dolmen, "slabs": build_slabs}

# ----------------------------------------------------------------------------------------------
# Catalogue des modeles
# ----------------------------------------------------------------------------------------------


def snow(zr, H, nz=0.42, off=None, zv=0.1, nzv=0.2):
    return dict(nz=nz, zmin=zr * H, zv=zv * H, nzv=nzv, off=off if off is not None else max(0.3, H * 0.006), f=0.05)


def cov(nz, off, zmin=-1e9, nzv=0.2, f=0.07):
    return dict(nz=nz, off=off, zmin=zmin, nzv=nzv, f=f)


MODELS = []


def model(name, cat, kind, pal_name, cover, biomes, notes, p):
    for b in biomes:
        assert b in BIOME_SLUGS, f"{name}: biome inconnu {b}"
    MODELS.append(dict(name=name, cat=cat, kind=kind, pal=pal_name, cover=cover, biomes=biomes, notes=notes, p=p))


def peak(H, R, **kw):
    p = dict(H=H, R=R, rmask=R * 0.7, prof="cone", top="apex", sides=40, layers=10, ledge=0.012, pw=1.05, skirt=0.5,
             lumps=[(4, 0.30, 3), (9, 0.09, 2)], nz=[(0.55, 0.05), (0.2, 0.024), (0.08, 0.01)],
             fac=(40, 0.13, 0.03), fis=(9, 0.35, 0.02, 0.022, True),
             band=dict(mode="hash", h=H / 9, frac=0.3, sx=0.35), cover=snow(0.5, H), ledges2=0.012)
    p.update(kw)
    return p


# --- pics de haute montagne -----------------------------------------------------------------
model("pic_haut_80", "pic", "tower", "gris_froid", "Snow", ["hauts_pics_enneiges", "glacier", "toundra", "taiga"],
      "Pic de 80 studs, flancs a contreforts, strates, calotte de neige.",
      peak(80, 26, lean=(5, -4), sides=36, layers=9, scat=dict(n=9, size=6),
           sats=[dict(t=0.35, az=1.0, h=0.42, r=0.35)]))
model("pic_haut_200", "pic", "tower", "gris_froid", "Snow", ["hauts_pics_enneiges", "glacier", "fjords"],
      "Pic de 200 studs avec deux epaulements et pieds d'eboulis.",
      peak(200, 56, lean=(14, 9), sides=48, layers=12, scat=dict(n=12, size=13),
           sats=[dict(t=0.3, az=2.4, h=0.34, r=0.3), dict(t=0.45, az=5.2, h=0.28, r=0.25)]))
model("pic_haut_450", "pic", "tower", "gris_froid", "Snow", ["hauts_pics_enneiges", "glacier"],
      "Massif de 450 studs : fut central, trois pointes satellites, neige au-dessus de 40 %.",
      peak(450, 120, lean=(26, -16), sides=56, layers=14, pw=1.15, lumps=[(5, 0.32, 3), (11, 0.1, 2), (3, 0.12, 1.5)],
           cover=snow(0.4, 450, off=2.2), scat=dict(n=14, size=30),
           sats=[dict(t=0.3, az=0.6, h=0.4, r=0.28), dict(t=0.4, az=2.6, h=0.32, r=0.24), dict(t=0.25, az=4.4, h=0.36, r=0.26)]))
# --- aiguilles ------------------------------------------------------------------------------
model("aiguille_80", "aiguille", "tower", "granit", "Snow", ["hauts_pics_enneiges", "glacier", "lacs_altitude"],
      "Aiguille de 80 studs, section cannelee, pointe inclinee.",
      peak(80, 12, pw=0.5, skirt=0.4, lean=(4, 3), sides=32, layers=11, lumps=[(6, 0.30, 2), (3, 0.14, 1.5)],
           cover=snow(0.65, 80, nz=0.5), scat=dict(n=6, size=4), fac=(20, 0.13, 0.03)))
model("aiguille_200", "aiguille", "tower", "granit", "Snow", ["hauts_pics_enneiges", "glacier"],
      "Aiguille de 200 studs flanquee de deux gendarmes.",
      peak(200, 26, pw=0.5, skirt=0.4, lean=(9, -7), sides=36, layers=13, lumps=[(6, 0.30, 2), (3, 0.14, 1.5)],
           cover=snow(0.55, 200, nz=0.5), scat=dict(n=8, size=9),
           sats=[dict(t=0.25, az=1.7, h=0.3, r=0.3), dict(t=0.4, az=4.4, h=0.22, r=0.25)]))
model("aiguille_450", "aiguille", "tower", "gris_froid", "Snow", ["hauts_pics_enneiges", "glacier"],
      "Aiguille geante de 450 studs, dents et couloirs.",
      peak(450, 56, pw=0.5, skirt=0.4, lean=(20, 14), sides=44, layers=15, lumps=[(6, 0.30, 2), (3, 0.14, 1.5), (11, 0.08, 2)],
           cover=snow(0.45, 450, nz=0.5, off=2.0), scat=dict(n=10, size=22),
           sats=[dict(t=0.22, az=0.4, h=0.28, r=0.28), dict(t=0.35, az=3.3, h=0.2, r=0.24)]))
# --- aretes ---------------------------------------------------------------------------------
model("arete_neige_260", "arete", "ridge", "gris_froid", "Snow", ["hauts_pics_enneiges", "glacier", "lacs_altitude"],
      "Arete de 260 studs, sommets alternes, selles et neige.",
      dict(W=260, D=84, base=24, hs=9, nx=78, ny=30, peaks=[(-0.62, 62, 0.28), (-0.2, 84, 0.3), (0.28, 70, 0.26), (0.7, 50, 0.22)],
           fac=(34, 0.1, 0.028), fis=(9, 0.18, 0.008, 0.016), band=dict(mode="hash", h=11, frac=0.3, sx=0.3),
           cover=snow(0.3, 84, nz=0.4, off=0.5, zv=0.12), scat=dict(n=10, size=5)))
model("arete_dentelee_150", "arete", "ridge", "schiste", "Snow", ["hauts_pics_enneiges", "toundra", "desert_rocheux"],
      "Crete tranchante en dents de scie, schiste fonce, neige legere.",
      dict(W=170, D=56, base=18, hs=6, nx=84, ny=26, sharp=1.1, prof=1.5, peaks=[(-0.8, 34, 0.12), (-0.6, 46, 0.12), (-0.34, 40, 0.1), (-0.1, 58, 0.14),
                                                                       (0.16, 44, 0.1), (0.4, 52, 0.12), (0.66, 36, 0.11), (0.86, 30, 0.1)],
           fac=(30, 0.12, 0.03), fis=(8, 0.2, 0.008, 0.018), band=dict(mode="hash", h=7, frac=0.4, sx=0.5),
           cover=snow(0.55, 58, nz=0.5, off=0.35, zv=0.1), scat=dict(n=8, size=3.5)))
model("crete_herbeuse_120", "arete", "ridge", "lande", "Moss", ["toundra", "lacs_altitude", "lande_bruyere", "prairie_vallonnee"],
      "Crete moussue basse de 120 studs, arrondie, bancs a nu en dessous.",
      dict(W=140, D=96, base=30, hs=5, nx=64, ny=36, sharp=0.8, wid=1.75, prof=0.8, peaks=[(-0.5, 46, 0.5), (0.12, 58, 0.46), (0.62, 40, 0.4)], rough=0.05,
           fac=(22, 0.12, 0.03), fis=(6, 0.2, 0.01, 0.02), band=dict(mode="noise", f=0.04, thr=0.2),
           cover=cov(0.5, 0.4, 0.0, nzv=0.07, f=0.05), scat=dict(n=7, size=3.2)))
# --- falaises -------------------------------------------------------------------------------
model("falaise_calcaire_a", "falaise", "tower", "calcaire", "Moss", ["falaises_calcaires", "cote_rocheuse", "fjords", "lande_bruyere"],
      "Pan de falaise de 170 studs, bancs regulier, diaclases verticales, sommet moussu.",
      dict(H=70, R=88, prof="mesa", ax=1.0, ay=0.3, n=6.0, sides=72, layers=14, ledge=0.02, talus=0.24, flare=0.3, taper=0.08, top="flat", capdz=1.2,
           lumps=[(3, 0.06, 2), (7, 0.03, 2)], nz=[(0.5, 0.03), (0.15, 0.014), (0.06, 0.006)], ledges2=0.016, S=140,
           fac=(22, 0.1, 0.02), fis=(16, 0.3, 0.03, 0.016, True), band=dict(mode="hash", h=10, frac=0.35),
           cover=cov(0.7, 0.7, 62, 0.15, 0.04), scat=dict(n=14, size=7, kx=1.05, ky=1.1)))
model("falaise_calcaire_b", "falaise", "tower", "calcaire", "Moss", ["falaises_calcaires", "cote_rocheuse", "fjords"],
      "Promontoire en gradins de 90 studs, evidements et eboulis au pied.",
      dict(H=90, R=70, prof="mesa", ax=1.0, ay=0.55, n=3.4, sides=64, layers=15, ledge=0.018, talus=0.2, flare=0.28, taper=0.1, tiers=3, tier_step=0.2,
           lumps=[(3, 0.12, 2), (5, 0.07, 2)], ledges2=0.014, S=130, fac=(24, 0.1, 0.024), fis=(12, 0.3, 0.03, 0.016, True),
           band=dict(mode="hash", h=12, frac=0.3), cover=cov(0.7, 0.7, 70, 0.15, 0.04), scat=dict(n=10, size=7, kx=1.0, ky=1.0)))
model("falaise_arche_a", "falaise", "arch", "calcaire", "Moss", ["falaises_calcaires", "cote_rocheuse", "fjords", "recifs"],
      "Grande arche naturelle de 110 studs de portee, piliers massifs, linteau mince.",
      dict(span=110, h=62, tc=9, tf=19, bc=16, bf=24, asym=0.25, rows=88, m=16, strata=7, fac=(26, 0.08, 0.02), fis=5,
           band=dict(mode="hash", h=8, frac=0.3), cover=cov(0.55, 0.5, 20, 0.2, 0.06), chips=9))
model("falaise_arche_b", "falaise", "arch", "calcaire", "Moss", ["falaises_calcaires", "cote_rocheuse", "lande_bruyere"],
      "Petite arche de 44 studs, passage pour joueurs.",
      dict(span=44, h=26, tc=4.2, tf=8.5, bc=7.5, bf=10.5, asym=0.2, rows=64, m=14, strata=3.2, fac=(18, 0.08, 0.02), fis=3,
           band=dict(mode="noise", f=0.08, thr=0.25), cover=cov(0.55, 0.3, 9, 0.2, 0.08), chips=7, sect=2.4))
# --- mesas et buttes ------------------------------------------------------------------------
_mesa = dict(prof="mesa", top="flat", capdz=1.0, ledge=0.02, nz=[(0.5, 0.03), (0.15, 0.015), (0.06, 0.006)])
model("mesa_gres_large", "mesa", "tower", "gres_rouge", "Sand", ["canyons_mesas", "desert_rocheux", "savane", "steppe"],
      "Mesa de 80 studs de haut sur 190 de large, bancs rouges alternes, talus et sable sur le plateau.",
      dict(_mesa, H=80, R=96, ax=1.0, ay=0.62, n=3.4, sides=68, layers=16, talus=0.24, flare=0.2, lumps=[(3, 0.16, 2), (6, 0.1, 2)],
           ledges2=0.018, S=150, fac=(26, 0.1, 0.022), fis=(14, 0.3, 0.03, 0.018, True),
           band=dict(mode="hash", h=10, frac=0.4, ph=3), cover=cov(0.75, 0.6, 76, 0.1, 0.04),
           scat=dict(n=14, size=8, kx=1.15, ky=1.15)))
model("mesa_gres_etroite", "mesa", "tower", "gres_rouge", "Sand", ["canyons_mesas", "desert_rocheux"],
      "Mesa etroite de 115 studs, murs verticaux, base evasee d'eboulis.",
      dict(_mesa, H=115, R=48, ax=1.0, ay=0.42, n=3.2, sides=52, layers=19, talus=0.2, flare=0.45, lumps=[(3, 0.14, 2), (7, 0.08, 2)],
           ledges2=0.016, S=110, fac=(22, 0.1, 0.022), fis=(10, 0.3, 0.03, 0.018, True), lean=(2.5, 1.5),
           band=dict(mode="hash", h=12, frac=0.4, ph=5), cover=cov(0.75, 0.6, 110, 0.1, 0.04), scat=dict(n=9, size=7, kx=1.0, ky=1.0)))
model("butte_terrasses_a", "mesa", "tower", "gres_ocre", "Sand", ["canyons_mesas", "desert_rocheux", "steppe"],
      "Butte a trois terrasses de 90 studs, ressauts larges.",
      dict(_mesa, H=90, R=66, ax=1.0, ay=0.8, n=2.8, sides=56, layers=15, tiers=3, tier_step=0.22, talus=0.14, flare=0.3, lumps=[(3, 0.1, 2), (5, 0.08, 2)],
           ledges2=0.014, S=120, fac=(24, 0.1, 0.022), fis=(10, 0.28, 0.03, 0.018, True),
           band=dict(mode="hash", h=12, frac=0.4, ph=2), cover=cov(0.7, 0.55, 40, 0.1, 0.05), scat=dict(n=9, size=6.5, kx=1.0, ky=1.0)))
model("butte_terrasses_b", "mesa", "tower", "gres_ocre", "Sand", ["canyons_mesas", "savane", "desert_rocheux"],
      "Butte ronde de 60 studs a quatre gradins fins.",
      dict(_mesa, H=60, R=44, ax=1.0, ay=0.9, n=2.4, sides=48, layers=16, tiers=4, tier_step=0.16, talus=0.12, flare=0.25, lumps=[(4, 0.1, 2)],
           ledges2=0.012, S=90, fac=(20, 0.1, 0.022), fis=(8, 0.3, 0.03, 0.018, True),
           band=dict(mode="hash", h=7.5, frac=0.4), cover=cov(0.7, 0.45, 30, 0.1, 0.05), scat=dict(n=7, size=5, kx=1.0, ky=1.0)))
_md = dict(prof="mesa", top="flat", capdz=1.0, ledge=0.02, nz=[(0.5, 0.03), (0.15, 0.015), (0.06, 0.006)], layers=14, sides=52, talus=0.22, flare=0.35,
           ledges2=0.016, fac=(18, 0.1, 0.022), fis=(8, 0.3, 0.03, 0.018, True), band=dict(mode="hash", h=9, frac=0.4), cover=cov(0.75, 0.5, 66, 0.1, 0.04))
model("mesa_double", "mesa", "multi", "gres_rouge", "Sand", ["canyons_mesas", "desert_rocheux", "savane"],
      "Deux mesas accolees (70 et 52 studs) separees par un col.",
      dict(common=dict(_md, S=110), parts=[dict(H=70, R=56, ax=1.0, ay=0.7, n=3.0, at=(-34, 0, 0), lumps=[(3, 0.12, 2)]),
                                          dict(H=52, R=40, ax=1.0, ay=0.8, n=3.0, at=(40, 8, 0), layers=11, lumps=[(4, 0.12, 2)], cover=cov(0.75, 0.5, 48, 0.1, 0.04),
                                               band=dict(mode="hash", h=9, frac=0.4, ph=4), scat=dict(n=6, size=5))]))
# --- pitons de plateau ----------------------------------------------------------------------
_pit = dict(prof="piton", top="flat", capdz=0.8, sides=28, ledge=0.03, nz=[(0.5, 0.022), (0.16, 0.011), (0.07, 0.004)], ledges2=0.012, ftilt=0.22,
            fac=(12, 0.12, 0.016), fis=(5, 0.3, 0.014, 0.014, True))
model("piton_plateau_a", "piton", "tower", "gres_ocre", "Sand", ["desert_rocheux", "canyons_mesas", "steppe", "salines"],
      "Piton de 60 studs a chapeau de gres plus large que le fut.",
      dict(_pit, H=60, R=14, layers=12, neck=0.4, cap=0.6, lumps=[(3, 0.14, 2)], band=dict(mode="hash", h=8, frac=0.4),
           cover=cov(0.7, 0.45, 55, 0.1, 0.05), scat=dict(n=7, size=4, kx=1.5, ky=1.5)))
model("piton_plateau_b", "piton", "tower", "calcaire", "Moss", ["plateau_foudroye", "falaises_calcaires", "lande_bruyere", "steppe"],
      "Piton de 90 studs, fut elance et chapeau moussu.",
      dict(_pit, H=90, R=15, layers=15, neck=0.34, cap=0.4, lumps=[(4, 0.16, 2), (7, 0.08, 2)], band=dict(mode="hash", h=9, frac=0.35),
           cover=cov(0.7, 0.55, 82, 0.1, 0.05), scat=dict(n=8, size=5, kx=1.5, ky=1.5)))
model("piton_double", "piton", "multi", "gres_rouge", "Sand", ["canyons_mesas", "desert_rocheux", "plateau_foudroye"],
      "Deux pitons jumeaux de 70 et 48 studs.",
      dict(common=dict(_pit, layers=12, cap=0.5, neck=0.38, band=dict(mode="hash", h=8, frac=0.4), cover=cov(0.7, 0.45, 42, 0.1, 0.05)),
           parts=[dict(H=70, R=13, at=(-9, 0, 0), lumps=[(3, 0.14, 2)], scat=dict(n=6, size=4, kx=2.0, ky=1.4)),
                  dict(H=48, R=10, at=(11, 4, 0), layers=9, lumps=[(4, 0.14, 2)], cover=cov(0.7, 0.4, 32, 0.1, 0.05))]))
# --- rochers isoles -------------------------------------------------------------------------
model("rocher_petit_a", "rocher", "boulder", "lande", None, ["prairie_vallonnee", "lande_bruyere", "foret_feuillus", "bocage_agricole", "steppe"],
      "Petit rocher de 4 studs, facettes et un eclat au pied.",
      dict(dim=(2.4, 2.0, 1.5), sub=4, facet=9, fissure=2, ribs=2, strata=(0.7, 0.14), band=dict(mode="noise", f=0.35, thr=0.3), chips=5))
model("rocher_petit_b", "rocher", "boulder", "gres_ocre", "Sand", ["desert_rocheux", "plages_dunes_cotieres", "savane", "desert_dunes"],
      "Petit galet de gres de 5 studs, sable sur le dessus.",
      dict(dim=(2.8, 2.2, 1.7), sub=4, facet=8, fissure=1, ribs=2, strata=(0.8, 0.2), band=dict(mode="parity", h=0.9, sx=0.5),
           cover=cov(0.72, 0.14, -1e9, 0.15, 0.4), chips=5))
model("rocher_moyen_a", "rocher", "boulder", "granit", "Moss", ["foret_feuillus", "foret_coniferes", "prairie_vallonnee", "marais_tempere", "jungle"],
      "Rocher moyen de 12 studs, mousse sur le dessus, deux tons.",
      dict(dim=(6.2, 5.0, 3.8), sub=4, facet=13, fissure=3, ribs=3, strata=(2.2, 0.5), band=dict(mode="hash", h=1.6, frac=0.35, sx=0.4),
           cover=cov(0.72, 0.22, -1e9, 0.2, 0.2), chips=7))
model("rocher_moyen_b", "rocher", "boulder", "gris_froid", "Snow", ["toundra", "taiga", "glacier", "foret_givree"],
      "Rocher moyen de 14 studs, calotte de neige.",
      dict(dim=(7.0, 5.0, 4.4), sub=4, facet=15, fissure=3, ribs=3, strata=(2.4, 0.5), band=dict(mode="noise", f=0.2, thr=0.15),
           cover=cov(0.7, 0.26, -1e9, 0.2, 0.2), chips=7))
model("rocher_gros_a", "rocher", "boulder", "granit", "Moss", ["foret_feuillus", "foret_coniferes", "marais_tempere", "cote_rocheuse", "jungle"],
      "Gros bloc de 28 studs, mousse, fissures et bancs a deux tons.",
      dict(dim=(14.0, 11.0, 9.0), sub=4, lump=0.2, facet=22, fissure=4, ribs=5, strata=(4.0, 0.9), band=dict(mode="hash", h=3.0, frac=0.35, sx=0.4),
           cover=cov(0.7, 0.4, -1e9, 0.2, 0.1), chips=5))
model("rocher_gros_b", "rocher", "boulder", "schiste", "Snow", ["toundra", "glacier", "taiga", "hauts_pics_enneiges", "foret_givree"],
      "Gros bloc fendu de 30 studs, neige sur le dessus.",
      dict(dim=(15.0, 11.0, 10.0), sub=4, lump=0.2, facet=26, fissure=3, ribs=4, split=True, strata=(4.4, 0.8), band=dict(mode="noise", f=0.1, thr=0.1),
           cover=cov(0.68, 0.45, -1e9, 0.2, 0.1), chips=5))
model("rocher_gros_c", "rocher", "boulder", "gres_ocre", "Sand", ["desert_rocheux", "canyons_mesas", "plages_dunes_cotieres", "savane", "desert_dunes"],
      "Gros bloc de gres de 28 studs, bancs marques, sable accumule.",
      dict(dim=(14.0, 12.0, 8.0), sub=4, lump=0.18, cut=0.5, facet=18, fissure=3, ribs=4, strata=(2.9, 1.2), band=dict(mode="parity", h=2.4, sx=0.3),
           cover=cov(0.72, 0.35, -1e9, 0.2, 0.1), chips=9))
# --- eboulis --------------------------------------------------------------------------------
model("eboulis_neige", "eboulis", "scree", "gris_froid", "Snow", ["hauts_pics_enneiges", "toundra", "glacier", "taiga"],
      "Eboulis de 22 blocs sous un pic, neige sur les faces hautes.",
      dict(n=22, smax=9, sx=9, sy=7, cover=cov(0.7, 0.2, -1e9, 0.2, 0.2), tone_b=0.3))
model("eboulis_gres", "eboulis", "scree", "gres_ocre", "Sand", ["desert_rocheux", "canyons_mesas", "savane", "plateau_foudroye"],
      "Eboulis de 20 blocs de gres, sable dans les creux.",
      dict(n=20, smax=8, sx=8, sy=6, cover=cov(0.7, 0.18, -1e9, 0.2, 0.2), tone_b=0.4))
model("eboulis_mousse", "eboulis", "scree", "calcaire", "Moss", ["falaises_calcaires", "foret_feuillus", "cote_rocheuse", "lande_bruyere", "marais_tempere"],
      "Eboulis de 16 gros blocs moussus au pied d'une falaise.",
      dict(n=16, smax=12, sx=10, sy=8, cover=cov(0.7, 0.26, -1e9, 0.2, 0.2), tone_b=0.3, stack=0.4))
# --- menhirs --------------------------------------------------------------------------------
_men = dict(prof="stele", top="dome", ax=1.0, ay=0.42, n=3.0, sides=26, layers=12, ledge=0.012, taper=0.22, nz=[(0.6, 0.018), (0.2, 0.008), (0.07, 0.004)],
            ledges2=0.006, ftilt=0.22, fac=(9, 0.14, 0.02), fis=(3, 0.4, 0.012, 0.02, True))
model("menhir_grave", "menhir", "tower", "lande", "Moss", ["lande_bruyere", "prairie_vallonnee", "champ_bataille_ancien", "cote_rocheuse"],
      "Menhir de 20 studs a gravures en creux, mousse au sommet.",
      dict(_men, H=20, R=3.2, slant=0.22, band=dict(mode="noise", f=0.2, thr=0.3), cover=cov(0.55, 0.16, 17.5, 0.2, 0.2), scat=dict(n=4, size=1.6, kx=1.4, ky=1.4),
           engrave=lambda H, R: [("h", H * 0.62, 0.55, 0.35, (-R * 1.2, R * 1.2)), ("h", H * 0.5, 0.55, 0.35, (-R * 1.2, R * 1.2)), ("h", H * 0.38, 0.55, 0.35, (-R * 1.2, R * 1.2)),
                                 ("v", 0.0, 0.5, 0.3, (H * 0.38, H * 0.62))]))
model("menhir_incline", "menhir", "tower", "granit", "Moss", ["lande_bruyere", "champ_bataille_ancien", "prairie_vallonnee", "cote_rocheuse"],
      "Menhir penche de 26 studs, sommet casse, eclats a terre.",
      dict(_men, H=26, R=4.0, ay=0.55, lean=(4.5, 1.2), slant=-0.35, layers=14, band=dict(mode="hash", h=2.0, frac=0.3), cover=cov(0.55, 0.18, 22.0, 0.2, 0.2),
           fac=(10, 0.14, 0.022), scat=dict(n=7, size=2.4, kx=1.5, ky=1.5, cov=True)))
model("trilithe_dolmen", "menhir", "dolmen", "granit", "Moss", ["lande_bruyere", "prairie_vallonnee", "champ_bataille_ancien", "cote_rocheuse", "toundra"],
      "Dolmen : deux piliers de 15 studs et une dalle de couverture.",
      dict(gap=7.5, cap_tilt=4,
           common=dict(_men, H=15, R=2.9, ay=0.5, layers=10, band=dict(mode="hash", h=2.0, frac=0.3), cover=cov(0.6, 0.14, 13.0, 0.2, 0.2), fac=(8, 0.2, 0.04)),
           cap=dict(H=3.4, R=11.0, ax=1.0, ay=0.5, n=3.0, prof="slab", top="flat", capdz=0.3, sides=34, layers=3, ledge=0.02, S=22,
                    nz=[(0.5, 0.04), (0.2, 0.02), (0.08, 0.008)], fac=(10, 0.2, 0.05), fis=(2, 0.4, 0.02, 0.03), lumps=[(3, 0.1, 2)])))
# --- dalles de lande ------------------------------------------------------------------------
_dal = dict(prof="slab", top="flat", ax=1.0, ay=0.7, n=2.8, sides=40, layers=3, ledge=0.03, S=30, nz=[(0.5, 0.05), (0.2, 0.03), (0.08, 0.012)],
            fac=(12, 0.2, 0.05), fis=(4, 0.4, 0.015, 0.03), lumps=[(3, 0.1, 2), (5, 0.06, 2)])
model("dalle_lande_plate", "dalle", "tower", "lande", "Moss", ["lande_bruyere", "toundra", "cote_rocheuse", "steppe"],
      "Dalle plate de 46 x 32 studs, fissures croisees, mousse.",
      dict(_dal, H=3.6, R=23, capdz=0.5, band=dict(mode="noise", f=0.12, thr=0.2), cover=cov(0.84, 0.2, -1e9, 0.22, 0.1),
           scat=dict(n=6, size=2.2, kx=1.0, ky=1.0, cov=True), fis=(6, 0.4, 0.015, 0.03)))
model("dalle_lande_inclinee", "dalle", "tower", "schiste", "Snow", ["toundra", "lande_bruyere", "taiga", "glacier"],
      "Dalle inclinee a 22 degres, a demi enterree, bords en escalier.",
      dict(_dal, H=4.2, R=18, ay=0.62, rot=(-22, 0), sink=2.4, ledges2=0.02, lh=0.5, band=dict(mode="hash", h=1.2, frac=0.4),
           cover=cov(0.8, 0.22, -1e9, 0.22, 0.1), scat=dict(n=5, size=2.0, kx=1.0, ky=1.0)))
model("dalles_empilees", "dalle", "slabs", "calcaire", "Moss", ["lande_bruyere", "falaises_calcaires", "cote_rocheuse", "prairie_vallonnee"],
      "Trois dalles empilees de 34, 26 et 18 studs.",
      dict(common=dict(_dal, R=17, S=30, band=dict(mode="noise", f=0.14, thr=0.2), cover=cov(0.84, 0.2, -1e9, 0.22, 0.1), fis=(3, 0.4, 0.015, 0.03)),
           slabs=[dict(H=4.0, R=17, ay=0.7), dict(H=3.4, R=13, ay=0.65, dx=1.5, dy=1.0, yaw=0.6), dict(H=3.0, R=9, ay=0.6, dx=-1.0, dy=-0.8, yaw=1.4)], chips=5))
# --- basalte --------------------------------------------------------------------------------
model("basalte_massif", "basalte", "basalt", "basalte", "Moss", ["cote_rocheuse", "volcan_actif", "plateau_foudroye", "champs_geothermiques"],
      "Massif de colonnes hexagonales (jusqu'a 26 studs), colonnes tombees et lichens.",
      dict(R=2.4, rc=15, H=26, fall=0.75, fallen=3, cover=cov(0.8, 0.15, 6, 0.1, 0.4), tone_b=0.25, chips=6))
model("basalte_orgue", "basalte", "basalt", "basalte", "Snow", ["cote_rocheuse", "plaine_cendres", "volcan_actif", "glacier", "terres_corrompues"],
      "Orgue basaltique de 36 studs, colonnes serrees et neige sur les tetes.",
      dict(R=2.0, rc=9.5, H=36, fall=0.55, fallen=2, cover=cov(0.8, 0.18, 8, 0.1, 0.4), tone_b=0.3, chips=5, joint=1.3))
model("basalte_pavage", "basalte", "basalt", "basalte", "Sand", ["cote_rocheuse", "plaine_cendres", "champs_geothermiques", "desert_rocheux"],
      "Pavage de colonnes courtes (8 studs), marches naturelles.",
      dict(R=2.8, rc=17, H=8.5, fall=0.35, fallen=2, cover=cov(0.8, 0.12, -1e9, 0.1, 0.4), tone_b=0.3, chips=5, joint=1.8))
# --- roches sculptees par le vent -----------------------------------------------------------
_mu = dict(prof="mushroom", top="dome", ax=1.0, ay=0.88, n=2.2, sides=36, layers=14, ledge=0.03, nz=[(0.5, 0.05), (0.18, 0.025), (0.07, 0.01)], ledges2=0.03,
           fac=(14, 0.12, 0.035), fis=(5, 0.3, 0.01, 0.02, False))
model("champignon_pierre_a", "champignon", "tower", "gres_ocre", "Sand", ["desert_rocheux", "canyons_mesas", "desert_dunes", "salines"],
      "Champignon de pierre de 26 studs, chapeau erode en bancs.",
      dict(_mu, H=26, R=11, stem=0.27, cap0=0.52, lumps=[(3, 0.14, 2), (5, 0.08, 2)], band=dict(mode="hash", h=3.6, frac=0.4),
           cover=cov(0.6, 0.3, 21, 0.15, 0.2), scat=dict(n=6, size=2.4, kx=1.0, ky=1.0)))
model("champignon_pierre_b", "champignon", "tower", "gres_rouge", "Sand", ["canyons_mesas", "desert_rocheux", "salines", "foret_petrifiee"],
      "Haute roche en champignon de 42 studs, fut etroit et chapeau penche.",
      dict(_mu, H=42, R=15, stem=0.22, cap0=0.62, lumps=[(3, 0.2, 2), (4, 0.1, 1.5)], layers=17, lean=(3, -2), ay=0.8, band=dict(mode="hash", h=4.5, frac=0.4),
           cover=cov(0.6, 0.35, 36, 0.15, 0.2), scat=dict(n=7, size=3.2, kx=1.0, ky=1.0)))
model("champignon_pierre_c", "champignon", "multi", "calcaire", "Moss", ["foret_petrifiee", "desert_rocheux", "plateau_foudroye", "lande_bruyere"],
      "Deux roches en champignon voisines (22 et 15 studs).",
      dict(common=dict(_mu, layers=12, band=dict(mode="hash", h=3.0, frac=0.35), cover=cov(0.6, 0.28, 12, 0.15, 0.2)),
           parts=[dict(H=22, R=9.5, stem=0.26, cap0=0.55, at=(-6, 0, 0), lumps=[(3, 0.14, 2)], cover=cov(0.6, 0.28, 17, 0.15, 0.2), scat=dict(n=5, size=2.0, kx=1.0, ky=1.0)),
                  dict(H=15, R=7, stem=0.3, cap0=0.5, at=(9, 3, 0), layers=9, lumps=[(4, 0.14, 2)], cover=cov(0.6, 0.24, 11, 0.15, 0.2))]))

# ----------------------------------------------------------------------------------------------
# Production, export, LOD, manifeste, apercu
# ----------------------------------------------------------------------------------------------


def make_asm(m, n):
    return Asm(m["pal"], m["cover"], n)


def build_model(m, fast):
    """Construit les pieces d'un modele ; reduit le detail si le budget est depasse."""
    q = 0.6 if fast else 1.0
    for attempt in range(5):
        rng = random.Random(f"{m['name']}-1")
        asm = make_asm(m, sum(map(ord, m["name"])))
        BUILDERS[m["kind"]](rng, asm, m["p"], q)
        weld(asm.parts)
        tris = {k: p.tris() for k, p in asm.parts.items() if not p.empty()}
        if max(tris.values()) <= PART_TRI_LIMIT and sum(tris.values()) <= MODEL_TRI_LIMIT:
            return asm.parts, tris, q
        q *= 0.8
        print(f"   budget depasse ({sum(tris.values())}), reduction du detail q={q:.2f}")
    raise RuntimeError(f"{m['name']}: budget de triangles impossible a tenir")


def snapshot(parts):
    snap = {}
    for k, p in parts.items():
        if p.empty():
            continue
        snap[k] = (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces])
    return snap


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def make_lod(root, ratio=0.3):
    tris = {}
    bpy.context.view_layer.update()
    for ob in list(root.children):
        mod = ob.modifiers.new("lod", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = ratio
        bpy.context.view_layer.update()
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        me = bpy.data.meshes.new_from_object(ev)
        ob.modifiers.remove(mod)
        old = ob.data
        ob.data = me
        bpy.data.meshes.remove(old)
        me.validate()
        me.calc_loop_triangles()
        tris[ob.name] = len(me.loop_triangles)
    return tris


def glb_info(path):
    """Relit un GLB : {piece: (triangles, min, max)} (axes GLB, Y haut)."""
    import struct
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    out = {}
    for me in j["meshes"]:
        for pr in me["primitives"]:
            a = j["accessors"][pr["attributes"]["POSITION"]]
            out[me["name"]] = (j["accessors"][pr["indices"]]["count"] // 3, a["min"], a["max"])
    return out


def check_lod(name):
    """Compare GLB principal et LOD1 : memes pieces, ratio de triangles, boite englobante."""
    A, B = glb_info(os.path.join(OUT, name + ".glb")), glb_info(os.path.join(OUT, name + "_LOD1.glb"))
    ta, tb = sum(v[0] for v in A.values()), sum(v[0] for v in B.values())
    pa = {k.split(".")[0] for k in A}
    pb = {k.split(".")[0] for k in B}
    lo = [min(v[1][i] for v in A.values()) for i in range(3)]
    hi = [max(v[2][i] for v in A.values()) for i in range(3)]
    lo2 = [min(v[1][i] for v in B.values()) for i in range(3)]
    hi2 = [max(v[2][i] for v in B.values()) for i in range(3)]
    size = max(h - l for h, l in zip(hi, lo))
    drift = max(max(abs(a - b) for a, b in zip(lo, lo2)), max(abs(a - b) for a, b in zip(hi, hi2))) / size
    ok = pa == pb and 0.15 <= tb / ta <= 0.45 and drift < 0.06 and all(v[0] > 0 for v in B.values())
    return {"ok": bool(ok), "ratio": round(tb / ta, 3), "derive_bbox": round(drift, 4), "pieces_identiques": pa == pb}


def export_model(m, parts, snap, fast, lod=True):
    name = m["name"]
    reset()
    root = instantiate(parts, name)
    export_glb(os.path.join(OUT, name + ".glb"))
    lod_tris = {}
    if lod:
        lod_tris = make_lod(root)
        export_glb(os.path.join(OUT, name + "_LOD1.glb"))
    return lod_tris


def update_manifest(entries, partial):
    path = os.path.join(OUT, "manifeste.json")
    data = {}
    if partial and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    old = {e["nom"]: e for e in data.get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = [mm["name"] for mm in MODELS]
    modeles = [old[n] for n in order if n in old]
    data = {
        "version": 1,
        "domaine": "rochers",
        "unite": "1 unite = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut)",
        "pieces": {"Rock": "masse de roche", "RockB": "autre ton (bancs, veines)", "Snow": "neige couvrante", "Moss": "mousse couvrante",
                   "Sand": "sable couvrant"},
        "modeles": modeles,
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


def label(text, loc, size):
    cu = bpy.data.curves.new("t_" + text, "FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("t_" + text, cu)
    ob.location = loc
    ob.rotation_euler = (math.radians(90), 0, 0)
    mat = bpy.data.materials.new("txt")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.01, 0.01, 0.01, 1)
    cu.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)


def render_sheet(items, path, cols, fast):
    """Planche : chaque modele est ramene a la meme taille apparente (la taille reelle est dans le manifeste)."""
    from common import srgb_to_linear
    reset()
    scene = bpy.context.scene
    cellx, celly, target = 11.5, 17.0, 8.6
    rows = math.ceil(len(items) / cols)
    for i, (name, snap, box) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        dx, dy, dz = box[1] - box[0], box[3] - box[2], box[5] - box[4]
        s = target / max(dx, dy, dz * 0.9, 1e-6)
        cx, cy = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = Part(k, rgb)
            for f in faces:
                pt.poly([Vector(((x - cx) * s, (y - cy) * s, z * s)) for x, y, z in f])
            parts[k] = pt
        instantiate(parts, name, (x0, y0, 0))
        label(name, (x0, y0 - 5.6, 0.4), 0.55)
    res = (1600, 900)
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6 if fast else 20
    try:
        scene.cycles.use_denoising = True
    except Exception:  # noqa: BLE001
        pass
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.35, 0.58, 0.95, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(48), 0, math.radians(32))
    scene.collection.objects.link(sun)
    ground_me = bpy.data.meshes.new("sol")
    s = 400
    ground_me.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (168, 164, 148)], 1)
    ground_me.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", ground_me))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(34)
    width = cols * cellx
    vert = (rows * celly * math.sin(el) + target * math.cos(el)) * 1.04
    cam.data.ortho_scale = max(width * 1.03, vert * res[0] / res[1])
    target_pt = Vector((0, 0, target * 0.18))
    cam.location = target_pt + Vector((0, -math.cos(el), math.sin(el))) * 200
    cam.rotation_euler = (target_pt - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 1000
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return a[a.index(n) + 1] if n in a and a.index(n) + 1 < len(a) else d
    only = {s for s in (val("--only") or "").split(",") if s}
    return dict(only=only or None, no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW), cols=int(val("--cols", 8)))


def main():
    import time
    t0 = time.time()
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    names = [m["name"] for m in MODELS]
    assert len(set(names)) == len(names), "noms en double"
    if opt["only"]:
        unknown = opt["only"] - set(names)
        assert not unknown, f"modeles inconnus : {sorted(unknown)}"
    entries, sheet = [], []
    for m in MODELS:
        if opt["only"] and m["name"] not in opt["only"]:
            continue
        t1 = time.time()
        parts, tris, q = build_model(m, opt["fast"])
        snap = snapshot(parts)
        box = bbox_of(snap)
        colors = {k: list(p.rgb) for k, p in parts.items() if not p.empty()}
        lod = export_model(m, parts, snap, opt["fast"])
        total = sum(tris.values())
        entries.append({
            "nom": m["name"], "categorie": m["cat"], "fichier": m["name"] + ".glb", "lod_fichier": m["name"] + "_LOD1.glb",
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(lod.values()), **lod}, "verification_lod1": check_lod(m["name"]),
            "taille": [round(box[1] - box[0], 1), round(box[3] - box[2], 1), round(box[5] - box[4], 1)],
            "couleurs_defaut": colors, "biomes": m["biomes"], "notes": m["notes"] + (" [mode rapide]" if opt["fast"] else ""),
        })
        sheet.append((m["name"], snap, box))
        if not entries[-1]["verification_lod1"]["ok"]:
            print("   !! LOD1 douteux", entries[-1]["verification_lod1"])
        if "--debug" in sys.argv:
            for k, (rgb, faces) in snap.items():
                pts = [c for fc in faces for c in fc]
                print("   dbg", k, len(faces), [round(min(c[i] for c in pts), 1) for i in range(3)], [round(max(c[i] for c in pts), 1) for i in range(3)])
        print(f"{m['name']:24s} {total:6d} tris  LOD {sum(lod.values()):5d}  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    update_manifest(entries, partial=bool(opt["only"]))
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s")
    if not opt["no_render"]:
        render_sheet(sheet, opt["prev"], opt["cols"], opt["fast"])
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
