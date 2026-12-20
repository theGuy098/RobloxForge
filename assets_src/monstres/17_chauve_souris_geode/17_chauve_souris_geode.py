# Monstre 17 (bête géode améthyste) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 17_chauve_souris_geode.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_17_chauve_souris_geode")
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
        b.inputs["Emission Strength"].default_value = .75   # 1.0 : couleur affichée = hex de la palette (vue Standard)
    M[c["id"]] = m
    if c["id"] == "claw_cream": b.inputs["Base Color"].default_value = hex_rgba("#E6CFCF")[:3] + (1,)
    if c["id"] == "shell_rim": b.inputs["Base Color"].default_value = tuple(x * .7 for x in col[:3]) + (1,)   # assombri : rendu de la capture plus sombre que le hex

# teinte dérivée (hors palette) pour la lèvre claire du bord de géode
_m = bpy.data.materials.new("mat_shell_rim_light"); _b = _m.node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = hex_rgba("#7C6BA2"); _b.inputs["Roughness"].default_value = .7; M["shell_rim_light"] = _m
_m = bpy.data.materials.new("mat_amethyst_deep"); _b = _m.node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = hex_rgba("#6A22B0"); _b.inputs["Roughness"].default_value = .35; M["amethyst_deep"] = _m
_m = bpy.data.materials.new("mat_horn_pale"); _b = _m.node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = hex_rgba("#A38BD3"); _b.inputs["Roughness"].default_value = .6; M["horn_pale"] = _m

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
CAP = dict(res=(640, 950), fov=50, dist=5.6, height=1.45, pitch=5.3, yaw=20.0, shift=(-0.034, -0.01))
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

# ======================================================================= helpers propres à la bête géode
import random
RND = random.Random(17)
def hexa(c, k): return (c[0]*k, c[1]*k, c[2]*k)

def crystal(base, d, L, r, tip=.35, sides=6, flat=1.0, bev=0.0, twist=0.5):
    """Cristal prismatique à pointe : base en `base`, axe `d`, longueur L, rayon r."""
    pts = []
    n = sides
    for i in range(n):
        a = 2*math.pi*i/n
        pts.append((r*math.cos(a), r*flat*math.sin(a), 0))
        a2 = 2*math.pi*(i+twist*.5)/n
        pts.append((r*.92*math.cos(a2), r*.92*flat*math.sin(a2), L*(1-tip)))
    pts.append((0, 0, L))
    bm = hull(pts, bev=bev, seg=1)
    base = Vector(base); d = Vector(d).normalized()
    return place(bm, base, frame(base, base + d, Vector((0, 0, 1))))

def basis(n, up_hint):
    z = Vector(n).normalized(); y = (Vector(up_hint) - z * Vector(up_hint).dot(z)).normalized(); x = y.cross(z)
    return Matrix((x, y, z)).transposed()

def shell_lathe(a, b, D, t=.13, n=16, rings=5):
    """Coque de géode en bol : surface de révolution elliptique (extérieur, lèvre, intérieur), axe +Z = ouverture."""
    prof = []
    for k in range(rings + 1):
        ph = math.radians(90 * k / rings); prof.append((math.sin(ph), -D * math.cos(ph)))
    prof.append((1 - t, 0.0))
    ti = 1 - t
    for k in range(rings, -1, -1):
        ph = math.radians(90 * k / rings); prof.append((ti * math.sin(ph), -(D - t * D * 1.2) * math.cos(ph) + .0))
    bm = bmesh.new(); rows = []
    for (rho, z) in prof:
        if rho < 1e-6: rows.append([bm.verts.new((0, 0, z))])
        else: rows.append([bm.verts.new((a * rho * math.cos(2*math.pi*i/n), b * rho * math.sin(2*math.pi*i/n), z)) for i in range(n)])
    for r0, r1 in zip(rows, rows[1:]):
        if len(r0) == 1:
            for i in range(n): bm.faces.new((r0[0], r1[(i+1) % n], r1[i]))
        elif len(r1) == 1:
            for i in range(n): bm.faces.new((r0[i], r0[(i+1) % n], r1[0]))
        else:
            for i in range(n):
                j = (i+1) % n; bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    return bm

def rim_ring(a, b, t, n=16, th=.05):
    """Lèvre claire du bord de la coque (anneau elliptique plein)."""
    bm = bmesh.new(); rr = []
    for (k, z) in ((1.0, th), (1 - t*1.15, th), (1 - t*1.15, -th), (1.0, -th)):
        rr.append([bm.verts.new((a*k*math.cos(2*math.pi*i/n), b*k*math.sin(2*math.pi*i/n), z)) for i in range(n)])
    for k in range(4):
        A, B = rr[k], rr[(k+1) % 4]
        for i in range(n):
            j = (i+1) % n; bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

# ======================================================================= CORPS
BY, BZ = .25, .42
body = sphere((.66, .80, .30), (0, BY + .15, BZ - .04), seg=14, rings=9)
rump = sphere((.55, .50, .34), (0, BY + .55, .42), seg=12, rings=8)
make("body_core", merge(body, rump), "body_dark")
make("chest", sphere((.50, .36, .28), (0, -.25, .44), seg=12, rings=8), "body_dark", parent="body_core")
make("neck", sphere((.26, .22, .22), (0, -.28, .56), seg=10, rings=7), "body_dark", parent="chest")

# ======================================================================= TETE (ellipsoïdes facettés, arcades, collerette de cristaux)
HY = -.40; HZ = .66
HSC = (1.02, 1.15, 1.7); HOFF = Vector((.28, .10, .10))
def hmake(name, bm, *a, **k):
    """make() avec l'échelle de la tête (autour du centre du museau)."""
    c = Vector((0, HY, HZ))
    for v in bm.verts:
        d = v.co - c; v.co = c + HOFF + Vector((d.x * HSC[0], d.y * HSC[1], d.z * HSC[2]))
    return make(name, bm, *a, **k)
# tête de dragon facettée : crâne en hull, plaque de sourcils sombre, museau carré, yeux en biais, oreilles, gueule
HC = Vector((.28, -.62, .78)); K = 1.22
def Q(v): return HC + Vector(v) * K
def P(*pts): return [tuple(Q(p)) for p in pts]
skull = hull(P((-.27, -.06, .24), (.27, -.06, .24), (-.27, .20, .26), (.27, .20, .26),
               (-.45, -.10, .06), (.45, -.10, .06), (-.46, .22, .08), (.46, .22, .08),
               (-.34, -.22, -.12), (.34, -.22, -.12), (-.34, .22, -.14), (.34, .22, -.14),
               (-.20, -.20, .20), (.20, -.20, .20)), bev=.03, seg=2)
make("head_c", skull, "body_dark", parent="neck")
make("snout", hull(P((-.17, -.20, .12), (.17, -.20, .12), (-.20, -.46, .04), (.20, -.46, .04),
                     (-.19, -.44, -.14), (.19, -.44, -.14), (-.19, -.20, -.14), (.19, -.20, -.14)), bev=.03, seg=2), "body_dark", parent="head_c")
make("nose_plate", hull(P((-.15, -.26, .16), (.15, -.26, .16), (-.18, -.44, .07), (.18, -.44, .07),
                          (-.15, -.12, .24), (.15, -.12, .24)), bev=.02, seg=1), "body_dark", parent="head_c")
for s_ in (-1, 1):
    make("nostril_%d" % s_, block((.07, .03, .05), tuple(Q((s_ * .10, -.465, .01))), bev=.008, seg=1), "shell_rim", parent="snout", smooth=False)
    # arcade sombre : plaque inclinée au-dessus de l'oeil
    make("brow_%d" % s_, hull(P((s_ * .12, -.24, .22), (s_ * .50, -.13, .16), (s_ * .54, .10, .12), (s_ * .22, .08, .30),
                                (s_ * .46, -.14, .05), (s_ * .16, -.24, .10)), bev=.02, seg=1), "body_dark", parent="head_c")
    make("ear_%d" % s_, hull(P((s_ * .28, .02, .24), (s_ * .50, .02, .16), (s_ * .50, .18, .14),
                               (s_ * .28, .18, .26), (s_ * .38, .10, .38)), bev=.012, seg=1), "body_dark", parent="head_c")
    # oeil en fente oblique, coin extérieur bas
    ey = [(s_ * .26, -.225, -.01), (s_ * .44, -.15, .06), (s_ * .44, -.15, -.02), (s_ * .32, -.215, -.065)]
    pe = P(*ey)
    make("eye_%d" % s_, hull(pe + [(x, y - .035, z) for (x, y, z) in pe]), "eye_yellow", parent="head_c", smooth=False)
# gueule : intérieur rose, langue, mâchoire, dents
MZ = HC.z - .17
make("mouth_c", block((.40, .20, .07), tuple(Q((0, -.34, -.16))), bev=.015, seg=1), "mouth_pink", parent="head_c")
make("tongue", hull(P((-.08, -.40, -.17), (.08, -.40, -.17), (0, -.47, -.22), (0, -.28, -.19), (-.06, -.28, -.12), (.06, -.28, -.12)), bev=.008, seg=1), "mouth_pink", parent="mouth_c", smooth=False)
make("jaw_c", hull(P((-.24, -.28, -.20), (.24, -.28, -.20), (-.18, -.46, -.26), (.18, -.46, -.26),
                     (-.22, -.12, -.30), (.22, -.12, -.30), (-.14, -.44, -.34), (.14, -.44, -.34)), bev=.03, seg=2), "body_dark", parent="head_c")
teeth_u, teeth_l = [], []
for x in (-.22, -.14, -.06, .06, .14, .22):
    teeth_u.append(crystal(tuple(Q((x, -.44 + abs(x) * .5, -.14))), (0, -.05, -1), .15 + (.03 if abs(x) < .1 else 0), .026, tip=.5, sides=4))
for x in (-.17, -.06, .06, .17):
    teeth_l.append(crystal(tuple(Q((x, -.45 + abs(x) * .5, -.24))), (0, -.1, 1), .10, .024, tip=.5, sides=4))
make("tooth_up", merge(*teeth_u), "tooth_white", parent="head_c", smooth=False)
make("tooth_low", merge(*teeth_l), "tooth_white", parent="jaw_c", smooth=False)
# cristaux-cornes derrière le crâne
make("horn_a", crystal((.04, HY + .00, HZ + .30), (-.18, -.05, 1), .44, .20, tip=.22, flat=.55, bev=.015), "horn_pale", parent="head_c")
make("horn_b", crystal((.36, HY + .00, HZ + .30), (.20, -.05, 1), .50, .20, tip=.22, flat=.55, bev=.015), "horn_pale", parent="head_c")
# collerette d'éclats lavande autour du crâne et de la mâchoire
col = []
for i in range(0):
    ang = math.radians(20 + i * 140 / 8)
    cx = .55 * math.cos(ang); cz = .30 * math.sin(ang)
    col.append(crystal((cx * .8 + HOFF.x, HY + .22 + HOFF.y, HZ + .02 + cz + HOFF.z), (cx * 2.0, .25, cz * 2.6 + .2), RND.uniform(.26, .40), .085, tip=.4, flat=.6))
for s_ in (-1, 1):
    for (zz, yy, L) in ((-.08, -.02, .34), (-.22, -.10, .30)):
        col.append(crystal((s_ * .42 + HOFF.x, HY + yy + HOFF.y, HZ + zz + HOFF.z), (s_ * 1.0, -.35, .0), L, .09, tip=.4, flat=.5))
make("collar_shards", merge(*col), "body_mid", parent="neck")
sp = []
for s in (-1, 1):
    sp.append(crystal((s * .30, HY + .0, .40), (s * .9, -.7, -.2), .40, .11, tip=.45, flat=.6))
    sp.append(crystal((s * .10, HY - .02, .34), (s * .3, -.9, -.5), .34, .09, tip=.45, flat=.6))
ck = []
for s_ in (-1, 1):
    cx = HC.x + s_ * .50
    ck.append(crystal((cx - s_ * .05, HC.y - .02, HC.z - .22), (s_ * .8, -.3, -.55), .34, .12, tip=.4, flat=.6))
    ck.append(crystal((cx - s_ * .12, HC.y - .10, HC.z - .34), (s_ * .5, -.6, -.7), .30, .11, tip=.4, flat=.6))
    ck.append(crystal((cx - s_ * .02, HC.y + .05, HC.z - .10), (s_ * 1.0, -.1, .15), .30, .10, tip=.4, flat=.6))
make("cheek_crystals", merge(*ck), "body_mid", parent="neck")
make("chest_spikes", merge(*sp), "body_mid", parent="chest")

# ======================================================================= PATTES AVANT (massives, calotte lavande large)
PY = -.50
for s, nm in ((-1, "L"), (1, "R")):
    px = s * (.68 if s < 0 else .82)
    make("paw_%s" % nm, block((.54, .46, .44), (px, PY, .22), bev=.06, seg=2, taper=(1, 1), bottom=(.96, .96)), "body_dark", parent="body_core")
    dome = sphere((.40, .34, .26), (px, PY, .42), seg=12, rings=8)
    bmesh.ops.delete(dome, geom=[v for v in dome.verts if v.co.z < .42 - .01], context='VERTS')
    make("paw_cap_%s" % nm, dome, "body_mid", parent="paw_%s" % nm)
    cl = []
    for k, dx in enumerate((-.27, 0, .27)):
        L = .32 if k == 1 else .27; yy = PY - .25; zt = .30
        w = .125
        yf = yy - .02
        pts = [(px + dx - w * .8, yf, zt), (px + dx + w * .8, yf, zt), (px + dx - w, yf, zt - L * .45), (px + dx + w, yf, zt - L * .45),
               (px + dx, yf - .06, zt - L), (px + dx, yf - .05, zt + .02),
               (px + dx - w * .8, yf + .12, zt - L * .1), (px + dx + w * .8, yf + .12, zt - L * .1), (px + dx, yf + .12, zt - L * .6)]
        cl.append(hull(pts, bev=.008, seg=2))
    make("claws_%s" % nm, merge(*cl), "claw_cream", parent="paw_%s" % nm)

# ======================================================================= AILES-GEODES (coques ouvertes + cristaux)
WA, WB, WD = .60, .78, .62
for s, nm, norm_yaw in ((-1, "L", 42), (1, "R", 42)):
    n = Vector((-s * math.sin(math.radians(norm_yaw)), -math.cos(math.radians(norm_yaw)), .12))
    LEAN = 12 if s < 0 else 30
    lean = Vector((s * math.sin(math.radians(LEAN)), 0, math.cos(math.radians(LEAN))))
    R = basis(n, lean)
    C = Vector((s * (.66 if s < 0 else .76), .24, 1.12))
    shell = shell_lathe(WA, WB, WD, t=.12, n=16, rings=5)
    place(shell, C, R)
    make("wing_shell_%s" % nm, shell, "shell_rim", parent="body_core")
    ring = rim_ring(WA, WB, .065, n=16, th=.03); place(ring, C, R)
    make("wing_rim_%s" % nm, ring, "shell_rim_light", parent="wing_shell_%s" % nm)
    # fond de géode
    fl = sphere((WA * .84, WB * .84, WD * .55), (0, 0, -.05), seg=14, rings=8)
    bmesh.ops.delete(fl, geom=[v for v in fl.verts if v.co.z > .02], context='VERTS')
    place(fl, C, R)
    make("wing_core_%s" % nm, fl, "amethyst_mid", parent="wing_shell_%s" % nm)
    cr_mid, cr_br, cr_dp = [], [], []
    for k in range(46):
        rho = math.sqrt(RND.random()) * .88; th = RND.random() * 2 * math.pi
        lu, lv = rho * math.cos(th), rho * math.sin(th)
        loc = Vector((WA * .84 * lu, WB * .84 * lv, -WD * .50 * (1 - rho * rho) - .03))
        dirv = Vector((-s * .55 + RND.uniform(-.3, .3), .50 + RND.uniform(-.3, .3), 1)).normalized()
        L = RND.uniform(.22, .40) * (1.15 - .5 * rho)
        c = crystal(loc, dirv, L, RND.uniform(.085, .14), tip=RND.uniform(.35, .5), sides=5 + (k % 2), flat=.85, twist=RND.random())
        place(c, C, R)
        r_ = RND.random()
        (cr_br if r_ < .28 else cr_dp if r_ < .6 else cr_mid).append(c)
    if cr_mid: make("wing_crystals_%s" % nm, merge(*cr_mid), "amethyst_mid", parent="wing_core_%s" % nm)
    if cr_dp: make("wing_crystals_deep_%s" % nm, merge(*cr_dp), "amethyst_deep", parent="wing_core_%s" % nm)
    if cr_br: make("wing_crystals_hi_%s" % nm, merge(*cr_br), "amethyst_bright", parent="wing_core_%s" % nm)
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "chauve_souris_geode.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 20 if os.environ.get("FAST") else 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.82, 0.90, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.25
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp_ = wn.new("ShaderNodeSeparateXYZ"); cr = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Generated"], sp_.inputs[0]); wl.new(sp_.outputs["Z"], cr.inputs[0])
cr.color_ramp.elements[0].position = 0.0; cr.color_ramp.elements[0].color = (.36, .60, .78, 1)
cr.color_ramp.elements[1].position = 0.55; cr.color_ramp.elements[1].color = (.13, .42, .70, 1)
wl.new(cr.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 38
chk.inputs["Color1"].default_value = (.115, .13, .20, 1); chk.inputs["Color2"].default_value = (.092, .105, .165, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.1; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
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
    if not os.environ.get("FAST"): shoot("capture_alpha", co, CAP["res"], transparent=True)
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
