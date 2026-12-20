# Éléphant de cirque (monstre 10) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python elephant_cirque.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_10_elephant_cirque")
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
HEADSET = []; HEAD_MODE = False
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
    if HEAD_MODE: HEADSET.append(name)
    return ob

# ======================================================================= caméra de la capture
# Cadrage déduit de reference.jpg (640x950) : FOV vertical ~70° (caméra Roblox), horizon à y=260 px,
# caméra à hauteur de tête, légèrement décalée côté blanc (+X).
CAP = dict(res=(640, 950), fov=40, pitch=7.97, yaw=41.46, shift=(0.0, 0.0))
CAP["loc"] = Vector((4.98, -6.41, 2.54))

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

# ======================================================================= outils supplémentaires (éléphant)
def ico(size, loc, subdiv=1, R=None):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1)
    bmesh.ops.scale(bm, vec=Vector((size[0] / 2, size[1] / 2, size[2] / 2)), verts=bm.verts)
    return place(bm, loc, R)

def resample(pts, radii, n):
    P = [Vector(p) for p in pts]; out = []; ro = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(n):
            t = k / n
            out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
            ro.append(radii[i] + (radii[i + 1] - radii[i]) * t)
    out.append(P[-1]); ro.append(radii[-1])
    return out, ro

def tube(pts, radii, sides=8, ridges=0.0, flat=(1, 1), cap=True):
    """Tube à section polygonale le long d'une polyligne (trompe, défenses). ridges : creux entre anneaux."""
    bm = bmesh.new(); rings = []
    P = [Vector(p) for p in pts]
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0))
        x = up.cross(t).normalized(); y = t.cross(x)
        r = radii[i] * (1 - ridges * (i % 2))
        rings.append([bm.verts.new(p + (x * math.cos(2 * math.pi * k / sides) * flat[0] + y * math.sin(2 * math.pi * k / sides) * flat[1]) * r) for k in range(sides)])
    for i in range(len(P) - 1):
        for k in range(sides):
            k2 = (k + 1) % sides
            bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    if cap:
        for ring in (rings[0], rings[-1][::-1]):
            bm.faces.new(ring)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def plate(pts3, thick, normal):
    """Polygone (éventuellement concave) 3D extrudé de +-thick/2 selon normal."""
    n = Vector(normal).normalized(); bm = bmesh.new()
    A = [bm.verts.new(Vector(p) + n * thick / 2) for p in pts3]
    B = [bm.verts.new(Vector(p) - n * thick / 2) for p in pts3]
    bm.faces.new(A); bm.faces.new(B[::-1])
    for i in range(len(pts3)):
        j = (i + 1) % len(pts3); bm.faces.new((A[i], B[i], B[j], A[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def star_pts(center, n, r_out, r_in, u, v, rot=0.0, jitter=0.0):
    out = []
    for i in range(2 * n):
        a = rot + math.pi * i / n; r = r_out if i % 2 == 0 else r_in
        if jitter and i % 2 == 0: r *= 1 + jitter * (((i * 7) % 5) - 2) / 2
        out.append(Vector(center) + Vector(u) * (r * math.cos(a)) + Vector(v) * (r * math.sin(a)))
    return out

def cam_basis():
    d = Vector((-math.sin(math.radians(CAP["yaw"])), math.cos(math.radians(CAP["yaw"])), 0))   # direction de visée (horizontale)
    right = Vector((math.cos(math.radians(CAP["yaw"])), math.sin(math.radians(CAP["yaw"])), 0))
    return d, right

def decal_front(name, target, poly_xz, mat, parent=None, th=.012, yfrom=-4.0):
    """Décor plat projeté selon +Y (vue de face) sur `target`."""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (x, z) in poly_xz:
        loc, nor, _, _ = tree.ray_cast(Vector((x, yfrom, z)), Vector((0, 1, 0)))
        if loc is None: print("décor hors cible", name, (x, z)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .002 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

# ======================================================================= CORPS
make("body_core", ico((1.75, 2.0, 1.0), (0, .25, 1.15), 2), "ivory", parent=None, smooth=False)
make("chest", ico((1.5, 1.1, 1.05), (0, -.45, 1.12), 1), "ivory", parent="body_core", smooth=False)
make("rump", ico((1.5, 1.1, 1.0), (0, .85, 1.12), 1), "ivory", parent="body_core", smooth=False)
make("cloth", ico((1.55, 1.6, .5), (0, .22, 1.40), 2), "purple", parent="body_core", smooth=False)
make("tail", tube([(0, 1.2, 1.1), (0, 1.40, .98), (0, 1.48, .78)], [.08, .06, .035], sides=5), "ivory", parent="rump", smooth=False)
make("tail_tuft", ico((.14, .14, .18), (0, 1.50, .70), 1), "navy", parent="tail", smooth=False)


def cyl_z(r1, r2, z0, z1, x, y, n=10, bev=0.0, seg=1, rot=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=z1 - z0)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=eul(0, 0, rot), verts=bm.verts)
    chamfer(bm, bev, seg)
    return place(bm, (x, y, (z0 + z1) / 2))

def bez(a, b, c, n=6):
    a, b, c = Vector(a), Vector(b), Vector(c)
    return [(a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t) for t in [i / n for i in range(n + 1)]]

# ======================================================================= PATTES (4) : pied à orteils, bracelet bleu marine doré, étoile rose
LEGS = {"fl": (.77, -.62), "fr": (-.77, -.62), "rl": (.77, 1.04), "rr": (-.77, 1.04)}
for k, (x, y) in LEGS.items():
    s = 1 if x > 0 else -1
    make("leg_" + k, block((.46, .5, .62), (x, y, .88), bev=.07, seg=2, taper=(1.1, 1.08)), "ivory", parent="body_core", smooth=False)
    fl = [place(hull([(0, 0, 0), (.09, .07, 0), (-.08, .08, 0), (0, 0, .24), (.03, -.08, .08)]), (x + dx, y + dy, 1.0 + dz), eul(0, 0, ang))
          for dx, dy, dz, ang in ((s * .21, -.16, .0, 10), (s * .13, -.25, .02, 30), (-s * .03, -.27, .04, -20), (s * .24, .08, .0, 60), (-s * .2, -.2, -.03, 5))]
    make("leg_" + k + "_fluff", merge(*fl), "ivory", parent="leg_" + k, smooth=False)
    make("band_" + k, cyl_z(.275, .27, .30, .56, x, y, n=10, bev=.01), "navy", parent="leg_" + k, smooth=False)
    make("band_gold_hi_" + k, cyl_z(.285, .285, .555, .59, x, y, n=10, bev=.004), "gold", parent="band_" + k, smooth=False)
    make("band_gold_lo_" + k, cyl_z(.285, .285, .275, .31, x, y, n=10, bev=.004), "gold", parent="band_" + k, smooth=False)
    ctr = Vector((x, y - .245, .43))
    make("star_" + k, plate(star_pts(ctr, 5, .125, .055, (1, 0, 0), (0, 0, 1), rot=math.pi / 2), .04, (0, -1, 0)), "pink", parent="band_" + k, smooth=False)
    make("foot_" + k, block((.52, .52, .24), (x, y + .02, .12), bev=.05, seg=1, taper=(.93, .9)), "ivory", parent="leg_" + k, smooth=False)
    toes = [block((.13, .22, .17), (x + dx, y - .30 + (.02 if abs(dx) > .15 else 0), .085), bev=.03, seg=1, taper=(.9, .8)) for dx in (-.195, -.065, .065, .195)]
    make("toes_" + k, merge(*toes), "ivory", parent="foot_" + k, smooth=False)

# ======================================================================= TÊTE
HEAD_MODE = True
HC = (0, -1.28, 1.5)
make("head", ico((1.0, .95, 1.0), HC, 1), "ivory", parent="chest", smooth=False)
make("cap", hull([(-.47, -1.62, 1.66), (.47, -1.62, 1.66), (-.40, -1.86, 1.80), (.40, -1.86, 1.80), (-.50, -1.20, 1.72), (.50, -1.20, 1.72), (-.46, -1.20, 2.00), (.46, -1.20, 2.00), (-.38, -1.55, 2.02), (.38, -1.55, 2.02), (-.30, -1.86, 1.95), (.30, -1.86, 1.95)], bev=.025, seg=1), "navy", parent="head", smooth=False)
# étoile du front : losange rose à 4 branches + cœur or
cs = Vector((0, -1.87, 1.78))
make("forehead_star", plate(star_pts(cs, 4, .19, .055, (1, 0, 0), (0, 0, 1), rot=math.pi / 2), .04, (0, -1, 0)), "pink", parent="cap", smooth=False)
make("forehead_star_core", plate(star_pts(cs + Vector((0, -.02, 0)), 4, .11, .04, (1, 0, 0), (0, 0, 1), rot=math.pi / 2), .03, (0, -1, 0)), "gold", parent="forehead_star", smooth=False)
# oreilles de pointe blanches (touffes de joue et de crâne)
for s in (1, -1):
    sp = [place(hull([(0, 0, 0), (.09, .09, 0), (-.09, .09, 0), (0, .04, .3)]), (s * px, py, pz), eul(rx, 0, rz)) for px, py, pz, rx, rz in
          ((.52, -1.55, 1.55, -50, s * 20), (.48, -1.4, 1.35, -70, s * 40), (.45, -1.2, 1.9, 10, s * 10))]
    make("cheek_tufts_" + ("p" if s > 0 else "m"), merge(*sp), "ivory", parent="head", smooth=False)
# yeux : orbite marine, œil ambre, pupille, reflet, sourcil or (plaques posées sur l'ellipsoïde de la tête)
HX, HY, HZ = 1.0 / 2, .95 / 2, 1.0 / 2
def on_head(x, z, lift):
    t = 1 - (x / HX) ** 2 - ((z - HC[2]) / HZ) ** 2
    y = HC[1] - HY * math.sqrt(max(t, .02)) * .93 - lift
    return Vector((x, y, z))
def eye_poly(s, pts, lift, th, mat, name, par):
    P3 = [on_head(s * (.33 + u), 1.46 + v, lift) for u, v in pts]
    make(name, plate(P3, th, (0, -1, .1)), mat, parent=par, smooth=False)
for s in (1, -1):
    sx = "p" if s > 0 else "m"
    # u : vers l'extérieur ; l'extrémité intérieure est plus basse (regard fâché)
    sock = [(-.23, -.08), (-.12, .09), (.16, .14), (.27, .07), (.2, -.10), (-.02, -.15)]
    eye = [(-.19, -.065), (-.10, .065), (.14, .105), (.23, .05), (.17, -.07), (-.01, -.115)]
    eye_poly(s, sock, .02, .03, "navy", "eye_socket_" + sx, "head")
    eye_poly(s, eye, .04, .03, "amber", "eye_" + sx, "eye_socket_" + sx)
    eye_poly(s, [(.0, .08), (.08, .08), (.09, -.07), (.0, -.08)], .06, .03, "navy", "eye_pupil_" + sx, "eye_" + sx)
    eye_poly(s, [(.035, .06), (.065, .06), (.065, .035), (.035, .035)], .08, .03, "ivory", "eye_glint_" + sx, "eye_" + sx)
    eye_poly(s, [(-.27, .07), (-.12, .15), (.19, .21), (.30, .13), (.27, .17), (.18, .26), (-.12, .22), (-.26, .12)], .045, .035, "gold", "brow_" + sx, "head")
# défenses crème + bague or
for s in (1, -1):
    sx = "p" if s > 0 else "m"
    tp = [(s * .42, -1.52, 1.10), (s * .46, -1.68, .94), (s * .45, -1.80, .78), (s * .42, -1.88, .66)]
    make("tusk_" + sx, tube(tp, [.15, .135, .105, .05], sides=6), "tusk", parent="head", smooth=False)
    make("tusk_ring_" + sx, ring_on(Vector(tp[1]) * .55 + Vector(tp[2]) * .45, (tp[2][0] - tp[1][0], tp[2][1] - tp[1][1], tp[2][2] - tp[1][2]), .10, .16, .055, n=12), "gold", parent="tusk_" + sx, smooth=False)

# ======================================================================= OREILLES : plaque violette en éventail (évasée vers l'extérieur et l'arrière), rebord ivoire, liseré or, rayures dorées
EAR = [(0, .45), (.4, .70), (.9, .76), (1.32, .46), (1.42, .18), (1.12, -.30), (.62, -.70), (.12, -.55)]
def ear(s):
    sx = "p" if s > 0 else "m"
    EARS = [(a * 1.15, b * 1.3) for a, b in EAR]
    t = math.radians(EAR_TILT); ph = math.radians(EAR_PHI if s > 0 else EAR_PHI_FAR)
    C = Vector((s * .40, -1.15, 1.20)); u = Vector((s * math.cos(ph), math.sin(ph), 0)); w = Vector((s * math.sin(ph), -math.cos(ph), 0)); v = w * math.sin(t) + Vector((0, 0, math.cos(t))); n = u.cross(v)
    P = lambda a, b, off=0.0, sc=1.0: C + u * (a * sc) + v * (b * sc) + n * off
    make("ear_" + sx, plate([P(a, b) for a, b in EARS], .10, n), "purple", parent="head", smooth=False)
    rim = [P(a, b) for a, b in EARS[:5]]
    segs = [segment(rim[i], rim[i + 1], .10, .17, bev=.025, seg=1, ext=(.03, .03)) for i in range(4)]
    make("ear_rim_" + sx, merge(*segs), "ivory", parent="ear_" + sx, smooth=False)
    low = [P(a, b) for a, b in EARS[4:]]
    segs = [segment(low[i], low[i + 1], .10, .15, bev=.02, seg=1, ext=(.02, .02)) for i in range(len(low) - 1)]
    make("ear_gold_edge_" + sx, merge(*segs), "gold", parent="ear_" + sx, smooth=False)
    segs = []
    inner = [P(a * .93 + .03, b * .88) for a, b in EARS[:5]]
    for off in (.056, -.056):
        segs += [segment(inner[i] + n * off, inner[i + 1] + n * off, .04, .012, bev=0, seg=1) for i in range(4)]
    make("ear_gold_line_" + sx, merge(*segs), "gold", parent="ear_" + sx, smooth=False)
    segs = []
    for k in range(4):
        a = k / 3
        S = (.30 + .62 * a, -.50 + .10 * a); E = (.55 + .85 * a, .66 - .28 * a); Cc = (S[0] + .30, S[1] + .15 + .25 * (1 - a))
        pts = [P(q.x, q.y) for q in [Vector(w) for w in bez(S, Cc, E, 6)]]
        for off in (.056, -.056):
            for i in range(6):
                segs.append(segment(pts[i] + n * off, pts[i + 1] + n * off, (.035, .07, .08, .075, .055, .03)[i], .012, bev=0, seg=1))
    make("ear_stripes_" + sx, merge(*segs), "gold", parent="ear_" + sx, smooth=False)
EAR_TILT = 38.0; EAR_PHI = 45.0; EAR_PHI_FAR = 35.0
ear(1); ear(-1)

HEAD_MODE = False
# ======================================================================= TROMPE (coordonnées monde) : tube à anneaux, bout mauve
TP = [(.27, -1.02, 1.00), (.34, -1.35, .76), (.10, -1.38, .50), (-.33, -1.42, .50), (-.79, -1.43, .60), (-1.18, -1.38, .72)]
TR = [.25, .245, .23, .20, .17, .15]
_tp, _tr = resample(TP, TR, 4)
make("trunk", tube(_tp, _tr, sides=8, ridges=.05, cap=False), "ivory", parent="head", smooth=False)
tipd = (Vector(_tp[-1]) - Vector(_tp[-2])).normalized()
tipp = [Vector(TP[-1]), Vector(TP[-1]) + tipd * .11 + Vector((0, 0, .02))]
make("trunk_tip", tube(tipp, [.152, .15], sides=8), "trunk_tip", parent="trunk", smooth=False)

# ======================================================================= CHAPITEAU
TC = (0, .21); TZ0, TZ1, TR0 = 1.52, 2.02, 1.06
def tent():
    bm = bmesh.new(); N = 16
    apex = bm.verts.new((TC[0], TC[1], TZ1))
    ring = [bm.verts.new((TC[0] + TR0 * math.cos(2 * math.pi * i / N), TC[1] + TR0 * math.sin(2 * math.pi * i / N), TZ0)) for i in range(N)]
    for i in range(N):
        j = (i + 1) % N; bm.faces.new((apex, ring[i], ring[j]))
    bm.faces.new(ring[::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm
make("tent_roof", tent(), ("red", "ivory"), parent="body_core", smooth=False, mat_fn=lambda p, c: p.index % 2 if p.index < 16 else 0)
make("tent_rim", cyl_z(TR0 + .035, TR0 + .035, TZ0 - .06, TZ0 + .0, TC[0], TC[1], n=16, bev=.008), "gold", parent="tent_roof", smooth=False)
make("tent_skirt", cyl_z(TR0 + .02, TR0 + .02, 1.40, TZ0 - .04, TC[0], TC[1], n=16, bev=.01), "purple", parent="tent_roof", smooth=False)
make("pole", cyl_z(.035, .05, TZ1 - .02, TZ1 + .22, TC[0], TC[1], n=6), "gold", parent="tent_roof", smooth=False)
make("pole_ball", sphere((.09, .09, .075), (TC[0], TC[1], TZ1 + .08), seg=10, rings=6), "gold", parent="pole", smooth=False)
cd, cr = cam_basis()
BEAM_Z = TZ1 + .06
beam = merge(*[segment((TC[0] + sx * .02, TC[1], BEAM_Z), (TC[0] + sx * .70, TC[1], BEAM_Z - .01), .06, .06, bev=.015, seg=1) for sx in (1, -1)])
make("pole_beam", beam, "gold", parent="pole", smooth=False)
tn = Vector((-cd.x, -cd.y, .15)).normalized()      # normale vers la caméra (plaques étoilées)
tu = tn.cross(Vector((0, 0, 1))).normalized(); tv = tu.cross(tn).normalized()
make("pole_star", plate(star_pts((TC[0], TC[1], TZ1 + .42), 12, .33, .23, tu, tv, rot=.2, jitter=.15), .10, tn), "gold", parent="pole", smooth=False)
make("pole_star_stem", cyl_z(.03, .03, TZ1 + .15, TZ1 + .38, TC[0], TC[1], n=6), "gold", parent="pole", smooth=False)
for s, nm in ((1, "pompom_p"), (-1, "pompom_m")):
    c = (TC[0] + s * .86, TC[1], BEAM_Z + .0)
    make(nm, plate(star_pts(c, 9, .27, .17, tu, tv, rot=.4, jitter=.3), .10, tn), "pink", parent="pole_beam", smooth=False)
    make(nm + "_core", plate(star_pts(c, 8, .1, .02, tu, tv, rot=.1), .03, tn), "ivory", parent=nm, smooth=False)
    make(nm + "_stem", cyl_z(.012, .012, BEAM_Z - .08, BEAM_Z - .04, c[0], c[1], n=4), "gold", parent=nm, smooth=False)

# ======================================================================= tête orientée vers la caméra (groupe transformé)
H0 = Vector((0, -1.28, 1.5)); HEAD_ROT = 15.06; HEAD_T = Vector((0.28, 0.344, -0.28)); HEAD_S = 0.757
HEAD_PARAMS = os.environ.get("HEAD_PARAMS")
if HEAD_PARAMS:
    _v = [float(t) for t in HEAD_PARAMS.split(",")]; HEAD_T = Vector(_v[:3]); HEAD_ROT = _v[3]; HEAD_S = _v[4]
HM = Matrix.Translation(HEAD_T) @ Matrix.Translation(H0) @ Matrix.Rotation(math.radians(HEAD_ROT), 4, 'Z') @ Matrix.Scale(HEAD_S, 4) @ Matrix.Translation(-H0)
if os.environ.get("DUMP_LM"):
    def _bc(n, key=None):
        ob = OBJ[n][0]; pts = [ob.location + v.co for v in ob.data.vertices]
        return key(pts) if key else sum(pts, Vector()) / len(pts)
    lm = {"eye_p": _bc("eye_p"), "eye_m": _bc("eye_m"), "star": _bc("forehead_star"), "trunk_tip": _bc("trunk_tip"),
          "tusk_p": min([ob for ob in [OBJ["tusk_p"][0]]], key=lambda o: 0) and _bc("tusk_p", lambda P: min(P, key=lambda v: v.z)),
          "ear_p": _bc("ear_p"), "ear_m": _bc("ear_m"), "cap": _bc("cap")}
    json.dump({k: list(v) for k, v in lm.items()}, open(os.environ["DUMP_LM"], "w"))
for n in HEADSET:
    ob = OBJ[n][0]; ob.data.transform(HM.to_3x3().to_4x4()); ob.location = HM @ ob.location
neck_a = Vector((0, -.5, 1.15)); neck_b = HM @ Vector((0, -1.28, 1.35))
make("neck", ovoid(neck_a, neck_b, .5, .5, seg=10, rings=6), "ivory", parent="chest", smooth=False)
bpy.context.view_layer.update()
# parentage (matrices à jour d'abord)
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
def cam_px(P):
    y = math.radians(CAP["yaw"]); pp = math.radians(CAP["pitch"])
    fwd = Vector((-math.sin(y) * math.cos(pp), math.cos(y) * math.cos(pp), -math.sin(pp))); right = Vector((math.cos(y), math.sin(y), 0)); up = right.cross(fwd)
    f = 475 / math.tan(math.radians(CAP["fov"]) / 2); v = Vector(P) - CAP["loc"]; zc = v.dot(fwd)
    return (round(320 + f * v.dot(right) / zc), round(475 - f * v.dot(up) / zc))
if os.environ.get("PRINT_PX"):
    for n in os.environ["PRINT_PX"].split(","):
        ob = OBJ[n][0]; pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
        c = sum(pts, Vector()) / len(pts); print("PX", n, cam_px(c))
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "elephant_cirque.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = int(os.environ.get("SAMPLES", 24))
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
def lin(r, g, b): return hex_rgba("#%02x%02x%02x" % (r, g, b))
world = bpy.data.worlds.new("W"); world.use_nodes = True
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.60, 0.52, 0.76, 1); wn["Background"].inputs[1].default_value = 0.8
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Generated"], sep.inputs[0]); wl.new(sep.outputs["Z"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = .5; ramp.color_ramp.elements[0].color = lin(172, 205, 224)
ramp.color_ramp.elements[1].position = .9; ramp.color_ramp.elements[1].color = lin(112, 178, 214)
wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 36
chk.inputs["Color1"].default_value = lin(78, 86, 112); chk.inputs["Color2"].default_value = lin(96, 105, 131)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 3.4; sun.color = (1.0, .90, .88); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = Vector((-.33, -.69, -.9)).to_track_quat("-Z", "Y").to_euler()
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
