# Rhinocéros à corne d'or — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 21_rhinoceros_corne_or.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
#   vues : capture (même cadrage que reference.jpg), face, profil, dessus, trois_quarts
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_21_rhinoceros_corne_or")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .75
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0   # 1.0 : couleur affichée = hex de la palette (vue Standard)
    M[c["id"]] = m

# ======================================================================= outils bmesh (coordonnées monde)
def chamfer(bm, off, seg=2):
    if off > 0:
        bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=off, offset_type='OFFSET',
                        segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)

def place(bm, loc, R=None):
    mat = Matrix.Translation(Vector(loc)) @ (R.to_4x4() if R is not None else Matrix.Identity(4))
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts)
    return bm

def eul(rx=0, ry=0, rz=0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz))).to_matrix()

def block(size, loc=(0, 0, 0), R=None, bev=.03, seg=2, taper=(1, 1), shear=(0, 0), bottom=(1, 1)):
    """Bloc chanfreiné arrondi. taper = échelle XY du dessus, bottom = échelle XY du dessous."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        t = v.co.z + .5
        sx = bottom[0] + (taper[0] - bottom[0]) * t; sy = bottom[1] + (taper[1] - bottom[1]) * t
        v.co = Vector((v.co.x * size[0] * sx + shear[0] * t, v.co.y * size[1] * sy + shear[1] * t, v.co.z * size[2]))
    chamfer(bm, bev, seg)
    return place(bm, loc, R)

def frame(a, b, up=Vector((0, 0, 1)), roll=0):
    z = (Vector(b) - Vector(a)).normalized()
    if abs(z.dot(up)) > .95: up = Vector((0, 1, 0))
    x = up.cross(z).normalized(); y = z.cross(x)
    return Matrix((x, y, z)).transposed() @ eul(0, 0, roll)

def segment(a, b, w, d, taper=(1, 1), bev=.03, seg=2, up=Vector((0, 0, 1)), roll=0, ext=(0, 0)):
    """Bloc tendu de a à b (section w x d), prolongé de ext[0] avant a et ext[1] après b."""
    a, b = Vector(a), Vector(b); u = (b - a).normalized()
    a2, b2 = a - u * ext[0], b + u * ext[1]
    L = (b2 - a2).length
    bm = block((w, d, L), (0, 0, L / 2), bev=bev, seg=seg, taper=taper)
    return place(bm, a2, frame(a2, b2, up, roll))

def hull(points, bev=0.0, seg=2):
    bm = bmesh.new()
    for p in points: bm.verts.new(Vector(p))
    res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    junk = [g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)]
    junk = list(set(junk))
    if junk: bmesh.ops.delete(bm, geom=junk, context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(2), verts=bm.verts[:], edges=bm.edges[:])
    chamfer(bm, bev, seg)
    return bm

def sphere(r, loc, seg=12, rings=8):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    return place(bm, loc)

def cyl_y(r1, r2, y0, y1, x, z, n=24, bev=0.0, seg=2):
    """Cylindre/tronc de cône d'axe Y, face r1 en y0, face r2 en y1."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=abs(y1 - y0))
    # create_cone : r1 en z=-d/2, r2 en z=+d/2 ; on envoie z -> y (z=-d/2 -> y0)
    R = Matrix(((1, 0, 0), (0, 0, 1 if y1 > y0 else -1), (0, -1 if y1 > y0 else 1, 0)))
    R = Matrix(((1, 0, 0), (0, 0, 1), (0, 1, 0))) if y1 > y0 else Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    bmesh.ops.transform(bm, matrix=R.to_4x4(), verts=bm.verts)
    chamfer(bm, bev, seg)
    return place(bm, (x, (y0 + y1) / 2, z))

def annulus_y(r_in, r_out, y0, y1, x, z, n=24, bev=.0, seg=2):
    """Anneau plein (rondelle) d'axe Y entre y0 (avant) et y1 (arrière)."""
    bm = bmesh.new(); rings = []
    for (r, y) in ((r_out, y0), (r_in, y0), (r_in, y1), (r_out, y1)):
        rings.append([bm.verts.new((x + r * math.cos(2 * math.pi * i / n), y, z + r * math.sin(2 * math.pi * i / n))) for i in range(n)])
    for k in range(4):
        A, B = rings[k], rings[(k + 1) % 4]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    chamfer(bm, bev, seg)
    return bm

def torus_y(R, r, x, y, z, n=24, m=8):
    bm = bmesh.new(); vs = []
    for i in range(n):
        a = 2 * math.pi * i / n; ring = []
        for j in range(m):
            b = 2 * math.pi * j / m
            rr = R + r * math.cos(b)
            ring.append(bm.verts.new((x + rr * math.cos(a), y + r * math.sin(b), z + rr * math.sin(a))))
        vs.append(ring)
    for i in range(n):
        for j in range(m):
            i2, j2 = (i + 1) % n, (j + 1) % m
            bm.faces.new((vs[i][j], vs[i2][j], vs[i2][j2], vs[i][j2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def ovoid(a, b, rw, rd, seg=14, rings=9, roll_axis=None):
    """Volume ovoïde (moufle, gantelet) tendu de a à b, demi-sections rw x rd."""
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = sphere((rw, rd, L / 2), (0, 0, 0), seg=seg, rings=rings)
    up = Vector((0, 0, 1)) if roll_axis is None else Vector(roll_axis)
    return place(bm, (a + b) / 2, frame(a, b, up))


def ring_on(center, axis, r_in, r_out, thick, n=20, bev=.008):
    """Bracelet (anneau plein) centré sur `center`, d'axe `axis`."""
    bm = annulus_y(r_in, r_out, -thick / 2, thick / 2, 0, 0, n=n, bev=bev, seg=1)
    # l'anneau est construit d'axe Y : on aligne Y local sur `axis`
    ax = Vector(axis).normalized(); ref = Vector((0, 0, 1)) if abs(ax.z) < .9 else Vector((1, 0, 0))
    x = ref.cross(ax).normalized(); z = x.cross(ax)
    R = Matrix((x, ax, z)).transposed()
    return place(bm, center, R)

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)   # biseaux lissés, grandes faces nettes (rendu « Roblox »)

def make(name, bm, mats, split=False, parent=None, smooth=True, mat_fn=None):
    """mats = id palette ; (gauche, droite) + split=True : coupe nette en x=0 (gauche = noir)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if split:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5,
                               plane_co=(0, 0, 0), plane_no=(1, 0, 0))
    BVH[name] = BVHTree.FromBMesh(bm)
    center = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-center, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ids = list(mats) if isinstance(mats, (tuple, list)) else [mats]
    for i in ids: me.materials.append(M[i])
    for p in me.polygons:
        c = p.center + center
        if mat_fn: p.material_index = mat_fn(p, c)
        elif split: p.material_index = 0 if c.x < 0 else 1
    if smooth:
        me.shade_smooth(); me.set_sharp_from_angle(angle=SMOOTH_ANGLE)
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= caméra de la capture
# Cadrage déduit de reference.jpg (640x950) : FOV vertical ~70° (caméra Roblox), horizon à y=260 px,
# caméra à hauteur de tête, légèrement décalée côté blanc (+X).
CAP = dict(res=(640, 950), fov=40, dist=5.7, height=2.05, pitch=9.4, yaw=12.0, shift=(-0.065, -0.009))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

def cap_dir_to(p):
    return (Vector(p) - CAP["loc"]).normalized()

def vein(name, target, pts, mat, w=.024, parent=None, from_cam=True, direction=(0, 1, 0), taper_ends=False):
    """Veine/décor brisé : points 3D approchés, projetés sur `target` (depuis la caméra de capture par défaut)."""
    tree = BVH[target]; hits = []
    dense = []
    for a_, b_ in zip(pts, pts[1:]):
        a_, b_ = Vector(a_), Vector(b_)
        for t_ in range(4): dense.append(a_.lerp(b_, t_ / 4))
    dense.append(Vector(pts[-1]))
    for p in dense:
        p = Vector(p)
        if from_cam:
            d = cap_dir_to(p); o = CAP["loc"]
        else:
            d = Vector(direction).normalized(); o = p - d * 1.5
        loc, nor, _, _ = tree.ray_cast(o, d)
        if loc is None: print("veine hors cible", name, tuple(p)); continue
        hits.append((loc + nor * .007, nor))
    parts = []
    n_seg = len(hits) - 1  # (densifié : 4 sous-segments par segment)
    for k, ((a, na), (b, nb)) in enumerate(zip(hits, hits[1:])):
        n = (na + nb).normalized(); t = (b - a); L = t.length
        if L < 1e-4: continue
        t.normalize(); s = n.cross(t).normalized()
        R = Matrix((s, n, t)).transposed()
        ww = w
        tp = (1, 1)
        if taper_ends and k == n_seg - 1: tp = (.15, 1)
        bm = block((ww, .018, L + (w * .9 if not (taper_ends and k == n_seg - 1) else 0)), bev=0, taper=tp)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        if taper_ends and k == 0:
            for v in bm.verts:
                if v.co.z < 0: v.co.x *= .15
        parts.append(place(bm, a, R))
    if parts: make(name, merge(*parts), mat, parent=parent or target, smooth=False)

def decal(name, target, poly_xz, mat, parent=None, th=.012):
    """Décor plat (œil, marque) : polygone (x,z) projeté depuis la caméra sur `target`, extrudé selon la normale."""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (x, z) in poly_xz:
        p = Vector((x, -.2, z)); d = cap_dir_to(p)
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], d)
        if loc is None: print("décor hors cible", name, (x, z)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .003 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

# ======================================================================= caméra (écrase celle de l'exemple)
CAP = dict(res=(640, 950), fov=50, dist=6.1, height=1.8, pitch=8.4, yaw=22.0, shift=(-0.10, 0.014), aim=(0, -0.1))
CAP["loc"] = Vector((CAP["aim"][0] + CAP["dist"] * math.sin(math.radians(CAP["yaw"])),
                     CAP["aim"][1] - CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

def torus_axis(R, r, loc, Rm, n=24, m=6, axis='y'):
    bm = torus_y(R, r, 0, 0, 0, n=n, m=m)
    if axis == 'z': bmesh.ops.transform(bm, matrix=eul(90, 0, 0).to_4x4(), verts=bm.verts)
    elif axis == 'x': bmesh.ops.transform(bm, matrix=eul(0, 0, 90).to_4x4(), verts=bm.verts)
    return place(bm, loc, Rm)

def cone_n(r1, r2, depth, loc, Rm, n=6):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=depth)
    bmesh.ops.translate(bm, vec=(0, 0, depth / 2), verts=bm.verts)
    return place(bm, loc, Rm)

def faceted(r, loc, seg=9, rings=6, R=None, jitter=0.0):
    return place(sphere(r, (0, 0, 0), seg=seg, rings=rings), loc, R)

H_R, H_O, H_RD, H_L = "hide_red", "hide_orange", "hide_dark", "hide_light"
def bands(zs, mats):
    """matériau selon la hauteur monde (rayures horizontales des pattes)."""
    def f(p, c):
        k = sum(1 for z in zs if c.z > z)
        return mats[k % len(mats)]  # indices de matériau
    return f

# ======================================================================= repère pixel -> monde (caméra de la capture)
_RM = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()
_F = (CAP["res"][1] / 2) / math.tan(math.radians(CAP["fov"] / 2))
def _ray(u, v):
    return _RM @ Vector(((u - 320 + CAP["shift"][0] * 950) / _F, -(v - 475 - CAP["shift"][1] * 950) / _F, -1))
def P(u, v, d):
    """point de la capture (u,v) à la profondeur d (distance le long de l'axe optique)."""
    r = _ray(u, v); return CAP["loc"] + r * d
def PZ(u, v, z):
    """point de la capture (u,v) sur le plan horizontal z."""
    r = _ray(u, v); return CAP["loc"] + r * ((z - CAP["loc"].z) / r.z)
YAW = math.radians(CAP["yaw"])
HX = Vector((math.cos(YAW), math.sin(YAW), 0)); HY = Vector((-math.sin(YAW), math.cos(YAW), 0))
def ringw(C, a, b, n=10, tilt=0.0):
    return [tuple(C + HX * a * math.cos(2 * math.pi * k / n + math.pi / n) + HY * b * math.sin(2 * math.pi * k / n + math.pi / n)
                  + Vector((0, 0, -tilt * a * math.cos(2 * math.pi * k / n + math.pi / n)))) for k in range(n)]
def slab(pts, d, t, bev=.02, seg=1, tilt=0.0):
    """plaque : polygone px extrudé de t en profondeur."""
    A = [tuple(P(u, v, d)) for (u, v) in pts]; B = [tuple(P(u, v, d + t)) for (u, v) in pts]
    return hull(A + B, bev=bev, seg=seg)
def decalp(name, target, pts_px, mat, th=.012, parent=None):
    tree = BVH[target]; pts = []; nsum = Vector()
    for (u, v) in pts_px:
        r = _ray(u, v).normalized(); loc, nor, _, _ = tree.ray_cast(CAP["loc"], r)
        if loc is None: print("décor hors cible", name, (u, v)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .002 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

FLAT = True
# ======================================================================= CORPS
make("body_core", sphere((.40, .50, .46), (.50, .85, 1.10), seg=10, rings=7), H_R, smooth=not FLAT)
# plaques d'épaule orange clair, empilées (capture : x 420-595, y 305-500)
make("shoulder_plate_a", slab([(425, 314), (500, 322), (516, 345), (506, 394), (430, 394), (414, 350)], 6.3, .55, bev=.03), H_L, parent="body_core", smooth=not FLAT)
make("shoulder_plate_b", slab([(494, 332), (556, 350), (568, 386), (532, 402), (470, 398)], 6.0, .55, bev=.03), H_L, parent="body_core", smooth=not FLAT)
make("shoulder_plate_d", slab([(446, 428), (468, 392), (530, 398), (546, 470), (490, 492), (450, 496)], 5.9, .55, bev=.03), H_L, parent="body_core", smooth=not FLAT)
make("shoulder_plate_c", slab([(520, 392), (556, 376), (588, 390), (600, 430), (592, 472), (572, 500), (540, 480), (520, 440)], 5.9, .5, bev=.04, seg=2), H_L, parent="body_core", smooth=not FLAT)
make("shoulder_mass", slab([(434, 332), (500, 326), (572, 372), (590, 430), (574, 490), (520, 498), (456, 494), (440, 430)], 6.5, .8, bev=.04), H_O, parent="body_core", smooth=not FLAT)
# crête rouge derrière la corne
make("crest", merge(slab([(335, 340), (362, 300), (402, 290), (432, 330), (432, 400), (382, 420), (336, 400)], 6.9, .7, bev=.03),
                    slab([(392, 270), (422, 288), (408, 322)], 7.1, .3, bev=.01)), H_R, parent="body_core", smooth=not FLAT)
make("tail", cone_n(.10, .02, .5, (.8, 1.6, 1.0), eul(-60, 0, 0), n=5), H_R, parent="body_core")

import math as _m
_sp = [P(552 + (4 + 34 * k / 15) * _m.cos(k * .55) * .85, 440 + (4 + 34 * k / 15) * _m.sin(k * .55), 5.0) for k in range(0, 16)]
vein("shoulder_spiral", "shoulder_plate_c", [tuple(p) for p in _sp], "spiral_red", w=.05)
# ======================================================================= PATTES
def leg(nm, c0, c1, v0, v1, hw0, hw1, d0, d1, hd0, hd1, vlev, cols, par, bulge=.06, tilt=0.0):
    """Patte oblique : lofts d'anneaux horizontaux entre deux points px ; une couleur par rayure."""
    rings = []
    for v in vlev:
        t = (v - v0) / (v1 - v0)
        u = c0 + (c1 - c0) * t; d = d0 + (d1 - d0) * t
        hw = (hw0 + (hw1 - hw0) * t) * (1 + bulge * math.sin(math.pi * t)); hd = hd0 + (hd1 - hd0) * t
        rings.append(ringw(P(u, v, d), hw * d / _F, hd, tilt=tilt))
    slabs = [hull(rings[k] + rings[k + 1], bev=.02, seg=1) for k in range(len(rings) - 1)]
    zs = [sum(q[2] for q in r) / len(r) for r in rings]
    hs = [sum(Vector(q).dot(HX) for q in r) / len(r) for r in rings]
    def band(p_, c):
        zc = c.z
        ha = hs[0]
        for k in range(len(zs) - 1):
            if zs[k + 1] <= zc <= zs[k]: ha = hs[k] + (hs[k + 1] - hs[k]) * (zs[k] - zc) / max(1e-6, zs[k] - zs[k + 1]); break
        zp = zc + tilt * (c.dot(HX) - ha)
        k = next((k for k in range(len(zs) - 1) if zs[k + 1] <= zp <= zs[k]), 0 if zp > zs[0] else len(zs) - 2)
        return cols[min(len(cols) - 1, max(0, k))]
    make(nm, merge(*slabs), (H_O, H_R), parent=par, smooth=not FLAT, mat_fn=band)
def toes(nm, par, us, vc, ws, hs_, d_len=.42, base=.2):
    bl = []
    for u, w, h in zip(us, ws, hs_):
        c = PZ(u, vc - 6, base)
        bl.append(block((w, d_len, h), tuple(c), eul(0, 0, CAP["yaw"]), bev=.07, seg=3, taper=(.72, .62)))
    make(nm, merge(*bl), "hoof_grey", parent=par, smooth=not FLAT)

# patte avant côté caméra (image droite) : pilier oblique du haut-droite vers le bas-gauche
leg("fleg_r", 510, 450, 470, 696, 66, 68, 6.1, 5.2, .46, .42, [470, 540, 575, 606, 650, 696], [1, 0, 1, 0, 0], "body_core", tilt=.85, bulge=.10)
toes("fleg_r_hooves", "fleg_r", [392, 446, 500], 702, [.26, .32, .28], [.32, .42, .34], d_len=.38)
# patte avant côté éloigné (image gauche)
leg("fleg_l", 226, 232, 470, 652, 48, 82, 6.3, 5.3, .40, .40, [470, 565, 610, 640, 652], [1, 0, 1, 0], "body_core", bulge=.04, tilt=.5)
toes("fleg_l_hooves", "fleg_l", [190, 238, 285], 678, [.24, .30, .26], [.30, .40, .32], d_len=.38)
# pattes arrière
leg("rleg_r", 566, 562, 520, 645, 40, 30, 6.9, 6.2, .34, .30, [520, 580, 610, 645], [1, 0, 1], "body_core", bulge=.0)
toes("rleg_r_hooves", "rleg_r", [549, 565, 582], 652, [.13, .15, .13], [.17, .2, .17], d_len=.3, base=.12)
leg("rleg_l", 340, 340, 580, 622, 44, 40, 7.0, 6.9, .3, .3, [580, 622], [1], "body_core", bulge=.0)
toes("rleg_l_hooves", "rleg_l", [318, 342, 366], 636, [.14, .16, .14], [.17, .2, .17], d_len=.3, base=.12)

# ======================================================================= TÊTE
make("head_skull", slab([(250, 505), (252, 440), (330, 420), (425, 425), (432, 500)], 5.7, .7, bev=.03), H_O, parent="body_core", smooth=not FLAT)
make("snout", slab([(252, 510), (428, 498), (425, 565), (305, 592), (255, 556)], 5.1, .8, bev=.035, seg=1), "face_cream", parent="head_skull", smooth=False)
make("chest_under", slab([(312, 598), (405, 590), (410, 622), (332, 636), (305, 616)], 5.7, .5, bev=.02), H_O, parent="body_core", smooth=not FLAT)
decalp("nostril_l", "snout", [(262, 524), (290, 522), (292, 550), (264, 552)], "nostril_dark")
decalp("nostril_r", "snout", [(366, 518), (394, 516), (395, 544), (368, 546)], "nostril_dark")
make("brow_r", slab([(385, 472), (418, 418), (466, 394), (474, 440), (444, 490), (396, 497)], 5.45, .5, bev=.03), H_O, parent="head_skull", smooth=not FLAT)
make("brow_l", slab([(220, 446), (255, 424), (275, 470), (270, 506), (232, 502)], 5.4, .5, bev=.03), H_O, parent="head_skull", smooth=not FLAT)
make("eye_r", slab([(384, 486), (406, 478), (420, 490), (416, 506), (390, 506)], 5.3, .08, bev=0), "eye_green", parent="head_skull", smooth=False)
make("ear_r", slab([(380, 455), (428, 398), (470, 388), (462, 455), (420, 478)], 5.6, .3, bev=.015), "ear_pink", parent="head_skull", smooth=not FLAT)
make("ear_l", slab([(222, 442), (252, 426), (270, 458), (242, 474)], 5.6, .25, bev=.015), "ear_pink", parent="head_skull", smooth=not FLAT)

# ======================================================================= CORNE + ANNEAUX + BOULE
_hb, _ht = P(322, 508, 5.45), P(283, 252, 5.45)
def ogive_horn(a, b, R, n=9, prof=.72):
    Rm = frame(a, b); L = (b - a).length; pts = []
    for t in (0, .12, .26, .42, .6, .78, .92):
        r = R * (1 - t) ** prof
        for k in range(n):
            ang = 2 * math.pi * k / n + .3 * t
            pts.append(Vector(a) + Rm @ Vector((r * math.cos(ang), r * math.sin(ang), L * t)))
    pts.append(Vector(b))
    return hull([tuple(p) for p in pts], bev=0.0)
make("horn", ogive_horn(_hb, _ht, .36, prof=.68), "gold", parent="head_skull", smooth=not FLAT)
make("horn_ring_1", torus_axis(.66, .032, tuple(P(294, 335, 5.6)), Matrix.Rotation(math.radians(24), 3, HX), n=40, m=6, axis='z'), "ring_cream", parent="horn")
make("horn_ring_2", torus_axis(.47, .032, tuple(P(310, 395, 5.5)), Matrix.Rotation(math.radians(24), 3, HX), n=40, m=6, axis='z'), "ring_cream", parent="horn")
make("ring_ball", sphere((.12, .12, .12), tuple(P(215, 290, 5.6)), seg=8, rings=6), "ball_red", parent="horn_ring_1", smooth=True)

# ======================================================================= parentage (matrices à jour d'abord)
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "rhinoceros_corne_or.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.86, 0.80, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.25, 0.52, 0.80, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=800); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 400
chk.inputs["Color1"].default_value = (.085, .10, .15, 1); chk.inputs["Color2"].default_value = (.10, .115, .17, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.6; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(40), math.radians(0), math.radians(62))
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

def shoot(name, cam_ob, res, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = transparent
    ground.is_shadow_catcher = transparent
    scene.camera = cam_ob; scene.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)

if "capture" in only:
    cam = bpy.data.cameras.new("cam_capture"); cam.sensor_fit = "VERTICAL"; cam.angle_y = math.radians(CAP["fov"])
    cam.shift_x, cam.shift_y = CAP["shift"]
    co = bpy.data.objects.new("cam_capture", cam); scene.collection.objects.link(co)
    co.location = CAP["loc"]; co.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
    shoot("capture_alpha", co, CAP["res"], transparent=True)
    shoot("capture", co, CAP["res"])
Dd = size * 4
views = {"face": Vector((0, -Dd, 0)), "profil": Vector((-Dd, 0, 0)),
         "dessus": Vector((0, -0.001, Dd)), "trois_quarts": Vector((Dd * .7, -Dd * .7, size * .8))}
for name, pos in views.items():
    if name not in only: continue
    cam = bpy.data.cameras.new("cam_" + name); cam.type = "ORTHO"; cam.ortho_scale = size * 1.15
    co = bpy.data.objects.new("cam_" + name, cam); co.location = center + pos
    scene.collection.objects.link(co)
    tr = co.constraints.new("TRACK_TO"); tr.target = tgt; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
    shoot(name, co, (640, 640))
print("rendu OK", out_dir)
