# Dragonnet 30 (rouge, ailes beige) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 30_dragonnet_rouge_ailes_beige.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_30_dragonnet_rouge_ailes_beige")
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

DRAG = Vector((.10, .38, 0))   # décalage du corps par rapport aux ailes (pose de la capture)
def make(name, bm, mats, split=False, parent=None, smooth=True, mat_fn=None):
    """mats = id palette ; (gauche, droite) + split=True : coupe nette en x=0 (gauche = noir)."""
    if not name.startswith('wing'): bmesh.ops.translate(bm, vec=DRAG, verts=bm.verts)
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
CAP = dict(res=(640, 950), fov=40, dist=7.2, height=1.80, pitch=5.8, yaw=55.0, shift=(0.0, -0.028))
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

# ======================================================================= outils spécifiques
def hsh(*a):
    return (math.sin(sum((i + 1) * 12.9898 * x for i, x in enumerate(a))) * 43758.5453) % 1.0

def ico(size, loc, R=None, jit=.0, sub=1, seed=0):
    """Icosphère facettée (low-poly) légèrement irrégulière, demi-axes = size."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    for v in bm.verts:
        k = 1 + jit * (hsh(v.co.x + seed, v.co.y, v.co.z) - .5) * 2
        v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2] * k))
    return place(bm, loc, R)

def pyr(base_c, tip, w, d=None, n=4, bev=0.0, up=Vector((0, 0, 1))):
    d = d or w
    a, b = Vector(base_c), Vector(tip)
    z = (b - a).normalized(); u = up if abs(z.dot(up)) < .95 else Vector((0, 1, 0))
    x = u.cross(z).normalized(); y = z.cross(x)
    pts = [a + x * math.cos(2 * math.pi * (i + .5) / n) * w / 2 + y * math.sin(2 * math.pi * (i + .5) / n) * d / 2 for i in range(n)]
    return hull(pts + [b], bev=bev, seg=1)

def mir(pts, s):
    return [(s * p[0], p[1], p[2]) for p in pts]

R_, RD, WH, BE, BL, EG, INK = "red", "red_dark", "white", "beige", "blue", "eye_gold", "ink"
FLAT = dict(smooth=False)

# ======================================================================= TRONC
TORSO_C = (0, .05, .58)
torso = merge(ico((.37, .44, .32), TORSO_C, jit=.08, seed=1),
              ico((.38, .38, .37), (0, -.30, .68), R=eul(-15, 0, 0), jit=.08, seed=2),      # poitrail / épaules
              ico((.30, .24, .27), (0, .27, .55), jit=.08, seed=3))                           # croupe
make("torso", torso, R_, **FLAT)
# bandeau blanc de gorge/poitrail : plaques empilées qui suivent la courbure
chain = [((0, -.62, 1.00), .24, .20), ((0, -.65, .86), .28, .20), ((0, -.63, .72), .31, .20),
         ((0, -.58, .59), .33, .20), ((0, -.50, .48), .32, .18)]
plates = []
for i, (c, w, hgt) in enumerate(chain):
    tilt = 20 - i * 6
    plates.append(block((w, .17, hgt), c, eul(tilt, 0, 0), bev=.03, seg=1, taper=(1.0, .9), bottom=(.92, 1)))
make("throat_chest_white", merge(*plates), WH, **FLAT, parent="torso")

# épaules (blocs facettés rouges autour des poings d'aile) et dos
for s, nm in ((-1, "L"), (1, "R")):
    make("shoulder_" + nm, ico((.17, .26, .24), (s * .33, -.20, .72), R=eul(0, 0, s * 15), jit=.1, seed=4 + s), R_, parent="torso", **FLAT)
# épines dorsales
spines = [pyr((0, -.05 + .24 * i, .86 - .05 * i), (0, .0 + .24 * i, .98 - .07 * i), .10 - .015 * i, bev=0) for i in range(3)]
make("spines", merge(*spines), RD, parent="torso", **FLAT)

# ======================================================================= COU + TÊTE
neck_pts = [(-.19, -.45, .80), (.19, -.45, .80), (-.17, -.35, .95), (.17, -.35, .95),
            (-.17, -.72, .93), (.17, -.72, .93), (-.14, -.68, 1.08), (.14, -.68, 1.08), (-.20, -.50, .60), (.20, -.50, .60)]
make("neck", hull(neck_pts, bev=.01, seg=1), R_, parent="torso", **FLAT)
HC = Vector((0, -.78, 1.06)); RH = eul(14, 0, 0); HS = .86    # tête légèrement piquée
def H(pts): return [HC + RH @ (Vector(p) * HS) for p in pts]
skull = [(-.18, .22, .17), (.18, .22, .17), (-.20, .22, -.10), (.20, .22, -.10), (-.23, 0, .13), (.23, 0, .13), (-.24, 0, -.08), (.24, 0, -.08),
         (-.19, -.17, .13), (.19, -.17, .13), (-.2, -.17, -.09), (.2, -.17, -.09), (-.12, -.34, .04), (.12, -.34, .04), (-.11, -.34, -.08), (.11, -.34, -.08),
         (-.14, .05, .20), (.14, .05, .20), (0, .15, .22)]
make("head", hull(H(skull), bev=.012, seg=1), R_, parent="neck", **FLAT)
jaw = [(-.17, -.02, -.07), (.17, -.02, -.07), (-.16, -.10, -.20), (.16, -.10, -.20), (-.10, -.54, -.04), (.10, -.54, -.04), (-.09, -.50, -.17), (.09, -.50, -.17),
       (-.14, .12, -.14), (.14, .12, -.14)]
make("jaw", hull(H(jaw), bev=.01, seg=1), WH, parent="head", **FLAT)
# cornes et crête blanches
horns = []
for s in (-1, 1):
    horns.append(hull(H([(s * .04, -.10, .17), (s * .24, -.04, .15), (s * .04, .10, .18), (s * .24, .14, .12), (s * .30, .27, .29), (s * .12, .20, .20)]), bev=0, seg=1))
    horns.append(hull(H([(s * .22, .00, .08), (s * .26, .14, .07), (s * .36, .06, .13), (s * .39, .26, .18), (s * .24, .15, .15)]), bev=0, seg=1))
horns.append(hull(H([(-.07, -.12, .16), (.07, -.12, .16), (-.06, .02, .18), (.06, .02, .18), (0, -.02, .27)]), bev=0, seg=1))
make("horns", merge(*horns), WH, parent="head", **FLAT)
for s, nm in ((-1, "L"), (1, "R")):
    make("brow_" + nm, hull(H([(s * .06, -.20, .17), (s * .22, -.10, .19), (s * .06, -.20, .10), (s * .22, -.07, .10), (s * .06, -.12, .22), (s * .22, -.02, .22)]), bev=0, seg=1), RD, parent="head", **FLAT)
    make("eye_" + nm, hull(H([(s * .205, -.185, .125), (s * .235, -.06, .135), (s * .205, -.185, .045), (s * .235, -.06, .055), (s * .245, -.12, .09)]), bev=0, seg=1), EG, parent="head", **FLAT)
    make("pupil_" + nm, hull(H([(s * .245, -.135, .105), (s * .252, -.105, .105), (s * .245, -.135, .06), (s * .252, -.105, .06)]), bev=0, seg=1), INK, parent="head", **FLAT)
    make("fang_" + nm, pyr(H([(s * .07, -.44, -.06)])[0], H([(s * .07, -.44, -.17)])[0], .04), WH, parent="head", **FLAT)
    make("ruff_" + nm, hull(H([(s * .22, .0, -.04), (s * .27, .10, -.03), (s * .22, .06, -.14), (s * .17, -.05, -.13)]), bev=0, seg=1), WH, parent="head", **FLAT)

# ======================================================================= PATTES AVANT
def fl_leg(s, x, y):
    tag = "L" if s < 0 else "R"
    pts = [(x - .17, y - .13, .66), (x + .17, y - .13, .66), (x - .17, y + .17, .66), (x + .17, y + .17, .66),
           (x - .11, y - .09, .14), (x + .11, y - .09, .14), (x - .11, y + .10, .14), (x + .11, y + .10, .14)]
    make("foreleg_" + tag, hull(pts, bev=.025, seg=1), R_, parent="torso", **FLAT)
    paw = ico((.12, .15, .07), (x, y - .07, .075), jit=.05, seed=7)
    make("forepaw_" + tag, paw, WH, parent="foreleg_" + tag, **FLAT)
    toes = [block((.085, .15, .09), (x + dx, y - .22, .05), bev=.025, seg=1) for dx in (-.055, .055)]
    make("foretoes_" + tag, merge(*toes), WH, parent="foreleg_" + tag, **FLAT)
fl_leg(-1, -.27, -.20)
fl_leg(1, .27, -.22)

# ======================================================================= PATTES ARRIÈRE
def rear_leg(s, x, y):
    tag = "L" if s < 0 else "R"
    thigh = ico((.17, .25, .27), (x, y, .50), jit=.08, seed=9 + s)
    shin = hull([(x - .10, y + .05, .30), (x + .10, y + .05, .30), (x - .10, y + .22, .12), (x + .10, y + .22, .12),
                 (x - .08, y - .02, .10), (x + .08, y - .02, .10)], bev=.01, seg=1)
    make("hindleg_" + tag, merge(thigh, shin), R_, parent="torso", **FLAT)
    foot = ico((.10, .15, .06), (x, y + .08, .06), jit=.04, seed=11)
    make("hindfoot_" + tag, foot, WH, parent="hindleg_" + tag, **FLAT)
    toes = [block((.065, .14, .085), (x + dx, y - .10, .045), bev=.02, seg=1) for dx in (-.07, 0, .07)]
    make("hindtoes_" + tag, merge(*toes), WH, parent="hindleg_" + tag, **FLAT)
rear_leg(-1, -.28, .27)
rear_leg(1, .30, .27)

# ======================================================================= QUEUE courte relevée
tail = hull([(-.11, .50, .50), (.11, .50, .50), (-.09, .56, .66), (.09, .56, .66), (-.12, .50, .66), (.12, .50, .66),
             (-.06, .70, .72), (.06, .70, .72), (-.05, .72, .82), (.05, .72, .82)], bev=.01, seg=1)
make("tail", tail, R_, parent="torso", **FLAT)
make("tail_tip", ico((.09, .09, .09), (0, .74, .86), jit=.1, sub=1, seed=5), WH, parent="tail", **FLAT)

# ======================================================================= AILES (dressées de chaque côté, plan ~YZ ; membrane bleue derrière)
WB = Vector((1.0, .0, .42)); WT = Vector((.82, .0, 1.78)); WTY = {-1: .0, 1: -.10}     # poing (base) et pointe de l'arête d'attaque (côté +x)
CHORD = Vector((.20, .98, 0)).normalized()
FX = {-1: 1.10, 1: .84}; FY = {-1: -.15, 1: -.08}
WBX = {-1: 1.0, 1: .88}; WTX = {-1: .82, 1: .76}
def WP(s, c, z, dx=0.0):
    t = (z - WB.z) / (WT.z - WB.z)
    p = Vector((FX[s], FY[s], WB.z)).lerp(Vector((WTX[s], WTY[s], WT.z)), t)
    return Vector((s * p.x + s * CHORD.x * c + dx, p.y + CHORD.y * c, z))

# polygones (corde c, z)
BEIGE_POLY = [(0, .42), (-.22, 1.36), (0, 1.78), (.40, 1.45), (.30, 1.05)]
BLUE_POLY = [(-.10, .90), (-.12, 1.20), (.02, 1.34), (.50, 1.30), (.72, 1.10), (.62, .75), (.30, .45)]

def wing(s):
    tag = "L" if s < 0 else "R"
    pts = []
    for (c, z) in BEIGE_POLY:
        pts += [WP(s, c, z), WP(s, c, z, s * .035)]
    B, T = BEIGE_POLY[0], BEIGE_POLY[2]
    for t in (.25, .5, .75):
        pz = B[1] + (T[1] - B[1]) * t
        pc = -.12 * math.sin(math.pi * t) - .0
        pts.append(WP(s, pc + .07, pz, s * .11 * math.sin(math.pi * t)))
    make("wing_sail_" + tag, hull(pts, bev=0, seg=1), BE, parent="torso", **FLAT)
    mp = []
    for (c, z) in BLUE_POLY:
        mp += [WP(s, c, z, -.07), WP(s, c, z, -.035)]
    make("wing_membrane_" + tag, hull(mp, bev=0, seg=1), BL, parent="wing_sail_" + tag, **FLAT)
    bx, by = s * FX[s], FY[s]
    fist = hull([(bx - .13, by - .11, .0), (bx + .13, by - .11, .0), (bx - .12, by + .12, .02), (bx + .12, by + .12, .02),
                 (bx - .10, by + .08, .50), (bx + .10, by + .08, .50), (bx - .09, by - .03, .55), (bx + .09, by - .03, .55),
                 (bx - .14, by - .30, .02), (bx + .14, by - .30, .02), (bx - .12, by - .26, .17), (bx + .12, by - .26, .17),
                 (bx - .13, by - .14, .30), (bx + .13, by - .14, .30)], bev=.025, seg=1)
    make("wing_fist_" + tag, fist, WH, parent="wing_sail_" + tag, **FLAT)

wing(-1); wing(1)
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "30_dragonnet_rouge_ailes_beige.blend"))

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
world.node_tree.nodes["Background"].inputs[1].default_value = 1.6
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Generated"], sp.inputs[0]); wl.new(sp.outputs["Z"], ramp.inputs[0]); wl.new(ramp.outputs[0], sky.inputs[0])
ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = (.51, .67, .76, 1)
ramp.color_ramp.elements[1].position = 0.28; ramp.color_ramp.elements[1].color = (.23, .55, .74, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexBrick"); chk.inputs["Scale"].default_value = 1.1
chk.offset = 0.0; chk.inputs["Mortar Size"].default_value = .035; chk.inputs["Mortar Smooth"].default_value = 0.0
chk.inputs["Brick Width"].default_value = 1.4; chk.inputs["Row Height"].default_value = .7
chk.inputs["Color1"].default_value = (.066, .082, .15, 1); chk.inputs["Color2"].default_value = (.074, .090, .165, 1); chk.inputs["Mortar"].default_value = (.10, .12, .20, 1)
mp = gmat.node_tree.nodes.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value = (0, 0, math.radians(-28))
tcg = gmat.node_tree.nodes.new("ShaderNodeTexCoord")
gmat.node_tree.links.new(tcg.outputs["Object"], mp.inputs[0]); gmat.node_tree.links.new(mp.outputs[0], chk.inputs["Vector"])
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.75; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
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
