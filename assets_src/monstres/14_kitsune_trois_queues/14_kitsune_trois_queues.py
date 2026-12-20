# Monstre 14 — Kitsune à trois queues — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 14_kitsune_trois_queues.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_14_kitsune_trois_queues")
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
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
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
CAP = dict(res=(640, 950), fov=40, dist=6.8, height=1.93, pitch=6.0, yaw=9.0, shift=(0.0, 0.0))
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


# ======================================================================= matériaux supplémentaires
def lin(r, g, b):
    return hex_rgba("#%02x%02x%02x" % (r, g, b))

mg = bpy.data.materials.new("mat_tail_gradient")
_n = mg.node_tree.nodes; _b = _n["Principled BSDF"]
_a = _n.new("ShaderNodeAttribute"); _a.attribute_name = "Col"; _a.attribute_type = "GEOMETRY"
mg.node_tree.links.new(_a.outputs["Color"], _b.inputs["Base Color"]); _b.inputs["Roughness"].default_value = .55
M["tail_gradient"] = mg

# ======================================================================= projection pixel -> monde (plan y = Yd)
def cam_rot():
    return Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()

def P(px, py, Yd):
    W_, H_ = CAP["res"]; f = (H_ / 2) / math.tan(math.radians(CAP["fov"]) / 2)
    cx = W_ / 2 + CAP["shift"][0] * H_; cy = H_ / 2 - CAP["shift"][1] * H_
    d = cam_rot() @ Vector(((px - cx) / f, -(py - cy) / f, -1)); d.normalize()
    t = (Yd - CAP["loc"].y) / d.y
    return CAP["loc"] + d * t

def ellipsoid(r, loc, seg=12, rings=8, R=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    return place(bm, loc, R)

def sub(bm):
    return bm

# ======================================================================= QUEUES : lames courbes, vraie épaisseur, dégradé + filets dorés
def catmull(pts, n=6):
    pts = [Vector(p) for p in pts]; out = []
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k in range(n):
            t = k / n
            out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1]); return out

GRAD = [(0.0, lin(190, 32, 30)), (.3, lin(226, 62, 38)), (.68, lin(244, 128, 40)), (.9, lin(248, 190, 56)), (1.0, lin(250, 212, 70))]
def grad(t):
    for (t0, c0), (t1, c1) in zip(GRAD, GRAD[1:]):
        if t <= t1:
            u = max(0, (t - t0) / (t1 - t0)); return tuple(c0[i] + (c1[i] - c0[i]) * u for i in range(4))
    return GRAD[-1][1]

def tail(name, ctrl, A, tw=.34, ph=0.0, stripes=(-.78, -.5, -.2, .1, .4, .7), grad_shift=0.0):
    """ctrl = points 3D de la colonne vertébrale (base -> pointe)."""
    sp = catmull(ctrl, 7); n = len(sp); m = 12
    bm = bmesh.new(); rings = []; frames = []
    cl = bm.loops.layers.float_color.new("Col")
    prevW = None
    for i, c in enumerate(sp):
        t = i / (n - 1)
        T = (sp[min(i + 1, n - 1)] - sp[max(i - 1, 0)]).normalized()
        V = (CAP["loc"] - c).normalized()
        W = T.cross(V).normalized()
        if prevW is not None and W.dot(prevW) < 0: W = -W
        prevW = W; N = W.cross(T).normalized()
        if N.dot(V) < 0: N = -N
        prof = math.sin(math.pi * min(1, .12 + .86 * t ** .85)) ** .75
        a = A * max(.02, prof * (1 - .12 * t) if t < .93 else prof * (1 - t) / .07 * .35 + .01)
        b = a * tw + .015
        ring = []
        for j in range(m):
            th = 2 * math.pi * j / m
            ring.append(bm.verts.new(c + W * a * math.cos(th) + N * b * math.sin(th)))
        rings.append(ring); frames.append((c, T, W, N, a, b, t))
    for i in range(n - 1):
        for j in range(m):
            j2 = (j + 1) % m
            bm.faces.new((rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]))
    for ring in (rings[0], rings[-1]):
        c = sum((v.co for v in ring), Vector()) / m
        cv = bm.verts.new(c)
        for j in range(m):
            try: bm.faces.new((ring[j], ring[(j + 1) % m], cv))
            except ValueError: pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    idx = {v: (i, j) for i, r in enumerate(rings) for j, v in enumerate(r)}
    for f in bm.faces:
        for l in f.loops:
            v = l.vert
            tt = (v.co.z - ZLO) / (ZHI - ZLO)
            l[cl] = grad(min(1, max(0, tt + grad_shift)))
    ob = make(name, bm, "tail_gradient", smooth=True)
    # filets dorés : rubans suivant la surface
    for k, u in enumerate(stripes):
        pts = []
        for (c, T, W, N, a, b, t) in frames:
            if t < .06 or t > .965: continue
            s = math.sqrt(max(0, 1 - u * u))
            nrm = (W * u / a + N * s / b).normalized()
            pts.append((c + W * a * u + N * b * s + nrm * .006, nrm, T))
        rb = bmesh.new()
        L = []; R = []
        for (p, nrm, T) in pts:
            sd = nrm.cross(T).normalized() * .0065
            L.append(rb.verts.new(p - sd)); R.append(rb.verts.new(p + sd))
        for i in range(len(L) - 1):
            rb.faces.new((L[i], L[i + 1], R[i + 1], R[i]))
        make(name + "_filet%d" % k, rb, "stripe_gold", parent=name, smooth=False)
    return ob

ZLO, ZHI = P(300, 520, .95).z, P(300, 262, .95).z
TY = .95   # profondeur des queues derrière le corps
tail("tail_left", [P(232, 487, TY + .15), P(206, 432, TY + .1), P(191, 372, TY), P(205, 324, TY), P(234, 293, TY - .05), P(258, 285, TY - .1), P(268, 295, TY - .12)], .34)
tail("tail_center", [P(330, 440, TY + .1), P(333, 392, TY + .05), P(344, 335, TY), P(370, 288, TY - .05), P(400, 262, TY - .1), P(424, 252, TY - .1), P(432, 262, TY - .12)], .35, grad_shift=-.1)
tail("tail_right", [P(440, 510, TY + .15), P(480, 464, TY + .1), P(512, 408, TY), P(521, 348, TY - .05), P(503, 308, TY - .1), P(470, 284, TY - .12), P(458, 294, TY - .13)], .38)

# ======================================================================= CORPS
BODY_Y = .35
tor = ellipsoid((.36, .85, .40), (0, BODY_Y, .82), seg=14, rings=9)
make("body_core", tor, "fur_white", smooth=False)
make("rump", ellipsoid((.36, .42, .36), (0, 1.0, .85), seg=12, rings=8), "fur_grey", parent="body_core", smooth=False)
make("back_line", hull([(-.05, -.2, 1.15), (.05, -.2, 1.15), (-.04, 1.1, 1.14), (.04, 1.1, 1.14), (-.12, 1.1, 1.08), (.12, 1.1, 1.08), (-.12, -.2, 1.08), (.12, -.2, 1.08)], bev=.01, seg=1), "fur_grey", parent="body_core", smooth=False)

CH = P(310, 575, -.62)
chest = ellipsoid((.34, .30, .30), CH, seg=10, rings=7)
make("chest_fluff", chest, "fur_white", parent="body_core", smooth=False)
# écharpes de poil : plaques effilées autour du poitrail
def shard(a, b, w, d, tp=(.35, 1), up=(0, 0, 1), bev=.006):
    return segment(a, b, w, d, taper=tp, bev=bev, seg=1, up=Vector(up))

def fan(name, items, parent, mats):
    parts = []
    for k, (a, b, w, d, tp) in enumerate(items):
        parts.append(shard(a, b, w, d, tp))
    return merge(*parts)

chest_shards = [
    # (pixel debut, pixel fin, profondeur, largeur, epaisseur)
    ((250, 560), (222, 602), -.6, .16, .05), ((268, 568), (252, 612), -.66, .14, .045),
    ((286, 582), (278, 622), -.7, .13, .045),
    ((350, 570), (372, 622), -.66, .16, .05), ((332, 578), (338, 628), -.7, .13, .045),
    ((375, 545), (398, 590), -.55, .16, .05),
    ((240, 535), (218, 560), -.5, .15, .045),
]
for i, (p0, p1, Yd, w, d) in enumerate(chest_shards):
    a, b = P(*p0, Yd), P(*p1, Yd)
    make("chest_shard_%d" % i, shard(a, b, w, d, (.25, 1), up=(0, 1, 0)), "fur_grey" if i % 2 else "fur_white", parent="chest_fluff", smooth=False)

# ======================================================================= TÊTE (construite en repère local, puis posée)
HC = P(325, 462, -.85)
HP = 14.0
def hplace(bm):
    return place(bm, HC, eul(HP, 0, 0))

def sk(x, z):  # profondeur y de la surface du crâne en (x,z) (repère local)
    v = 1 - (x / .27) ** 2 - ((z - .03) / .245) ** 2
    return -.25 * math.sqrt(max(v, 0))

skull = ellipsoid((.27, .25, .245), (0, 0, .03), seg=12, rings=8)
make("head", hplace(skull), "fur_white", parent="chest_fluff", smooth=False)
muz = hull([(-.15, -.14, .12), (.15, -.14, .12), (0, -.2, .175), (-.16, -.16, -.09), (.16, -.16, -.09), (-.12, -.2, -.17), (.12, -.2, -.17),
            (-.055, -.46, -.0), (.055, -.46, -.0), (-.06, -.44, -.11), (.06, -.44, -.11), (0, -.43, .03), (0, -.46, -.13)], bev=.008, seg=1)
make("muzzle", hplace(muz), "fur_white", parent="head", smooth=False)
make("nose", hplace(ellipsoid((.055, .035, .035), (0, -.47, -.04), seg=8, rings=6)), "nose_dark", parent="muzzle", smooth=True)
make("mouth_line", hplace(hull([(-.002, -.46, -.07), (.002, -.46, -.07), (-.002, -.45, -.135), (.002, -.45, -.135), (-.04, -.4, -.145), (.04, -.4, -.145), (-.04, -.395, -.15), (.04, -.395, -.15)])), "nose_dark", parent="muzzle", smooth=False)

def surf_poly(pts, lift, name, mat, parent, th=.012):
    """polygone (x,z local) collé sur le crâne, épaisseur th, posé comme la tête."""
    ps = [Vector((x, sk(x, z) - lift, z)) for x, z in pts]
    n = [Vector((p.x * .6, p.y * 1.0, (p.z - .03) * .7)).normalized() for p in ps]
    bm = hull(ps + [p + nn * th for p, nn in zip(ps, n)])
    return make(name, hplace(bm), mat, parent=parent, smooth=False)

def almond(I, O, wd, bulge):
    I, O = Vector(I), Vector(O); d = O - I; nrm = Vector((-d.y, d.x)); nrm.normalize()
    up_ = nrm if nrm.y > 0 else -nrm
    pts = []
    for t, w in ((0, 0), (.25, wd * .85 * bulge), (.55, wd * 1.0 * bulge), (.82, wd * .5), (1, 0), (.7, -wd * .55), (.35, -wd * .7)):
        q = I + d * t + up_ * w
        pts.append((q.x, q.y))
    return pts

for s in (-1, 1):
    I = (s * .115, -.045); O = (s * .245, .062)
    blk = almond((I[0] - s * .02, I[1] - .035), (O[0] + s * .035, O[1] + .05), .075, 1.0)
    grn = almond(I, O, .036, 1.0)
    if s < 0: blk = blk[::-1]; grn = grn[::-1]
    surf_poly(blk, .0, "eye_outline_%s" % ("L" if s < 0 else "R"), "nose_dark", "head", th=.012)
    surf_poly(grn, .01, "eye_%s" % ("L" if s < 0 else "R"), "eye_green", "head", th=.012)
    # traits rouges du front et sous les yeux
    f1 = [(s * .115, .135), (s * .15, .125), (s * .09, .005), (s * .065, .02)]
    surf_poly(f1[::1] if s > 0 else f1[::-1], .004, "mark_front_%s" % ("L" if s < 0 else "R"), "red_mark", "head", th=.01)
    for k, (x0, z0, x1, z1) in enumerate(((.12, -.085, .31, -.005), (.13, -.12, .28, -.075))):
        pl = [(s * x0, z0), (s * x1, z1), (s * x1, z1 - .026), (s * x0, z0 - .03)]
        surf_poly(pl if s > 0 else pl[::-1], .004, "mark_joue_%s%d" % ("L" if s < 0 else "R", k), "red_mark", "head", th=.01)

# ruffs de joues : plaques effilées en éventail (repère local de la tête)
def plate(a, b, w, t, k, s_):
    """plaque de poil : bord intérieur large, bord extérieur plus étroit et biseauté."""
    a = Vector(a); b = Vector(b)
    j = ((k * 37) % 7 - 3) / 3.0
    pts = []
    for sy in (-1, 1):
        for sz in (-1, 1):
            pts.append(a + Vector((0, sy * w * .5, sz * t * .5)))
    for sy, ow in ((-1, .3 + .14 * j), (1, .26 - .12 * j)):
        for sz in (-1, 1):
            pts.append(b + Vector((0, sy * w * ow + j * .02, sz * t * .45 + j * .05 * (1 if sy > 0 else -.5))))
    return hull(pts, bev=.006, seg=1)

cheek = [
    ((.14, -.05, .16), (.34, -.04, .22), .17, .085, "fur_white"), ((.16, -.05, .10), (.41, -.02, .12), .19, .085, "fur_grey"),
    ((.17, -.05, .035), (.43, -.03, .03), .20, .085, "fur_white"), ((.17, -.06, -.03), (.41, -.02, -.07), .20, .085, "fur_grey"),
    ((.16, -.07, -.09), (.38, -.04, -.14), .18, .08, "fur_white"), ((.14, -.09, -.15), (.30, -.05, -.21), .15, .07, "fur_grey"),
]
for s_ in (-1, 1):
    for k, (a, b, w, d, mt) in enumerate(cheek):
        a = Vector((a[0] * s_, a[1], a[2])); b = Vector((b[0] * s_ * (1.08 if s_ > 0 else 1), b[1], b[2]))
        make("cheek_ruff_%s%d" % ("L" if s_ < 0 else "R", k), hplace(plate(a, b, w, d, k + (3 if s_ > 0 else 0), s_)), mt, parent="head", smooth=False)
make("chin_ruff", merge(*[hplace(shard(Vector(a), Vector(b), w, d, (.4, .9), up=(1, 0, 0))) for a, b, w, d in (
    ((0, -.2, -.14), (0, -.3, -.33), .18, .05), ((.1, -.18, -.13), (.17, -.25, -.3), .1, .04), ((-.1, -.18, -.13), (-.17, -.25, -.3), .1, .04))]), "fur_white", parent="head", smooth=False)

# oreilles : lame grise + liseré rouge derrière
def ear(side, tip, bl, br, nm):
    th = .05
    pts = [Vector(p) for p in (tip, bl, br)]
    fr = hull(pts + [p + Vector((0, th, 0)) for p in (pts[1], pts[2])] + [pts[0] + Vector((0, th * .4, 0))], bev=.004, seg=1)
    make("ear_" + nm, fr, "fur_grey", parent="head", smooth=False)
    k = Vector((-side * .028, .05, .03))
    rd = hull([pts[0] + k + Vector((-side * .015, 0, .02)), pts[1] + Vector((-side * .02, .03, 0)), pts[2] + Vector((0, .03, 0)), pts[1] + Vector((-side * .02, .07, 0)), pts[2] + Vector((0, .07, 0)), pts[0] + k + Vector((0, .05, 0))])
    make("ear_rim_" + nm, rd, "red_mark", parent="head", smooth=False)

ear(-1, P(228, 326, -.9), P(215, 445, -.78), P(292, 478, -.83), "L")
ear(1, P(355, 348, -.85), P(312, 452, -.82), P(382, 472, -.78), "R")

# ======================================================================= CORDE, CLOCHETTE, POMPON
rope_ctrl = [P(228, 505, -.5), P(240, 535, -.72), P(268, 560, -.84), P(305, 570, -.88), P(345, 560, -.84), P(375, 535, -.72), P(392, 510, -.52)]
rs = catmull(rope_ctrl, 8)
rb = []
nR = len(rs)
for strand in range(3):
    ph = strand * 2 * math.pi / 3
    ring_pts = []
    for i, c in enumerate(rs):
        T = (rs[min(i + 1, nR - 1)] - rs[max(i - 1, 0)]).normalized()
        s1 = T.cross(Vector((0, 0, 1))).normalized(); s2 = T.cross(s1)
        ang = ph + i * .75
        ring_pts.append(c + (s1 * math.cos(ang) + s2 * math.sin(ang)) * .026)
    bm = bmesh.new(); mm = 6; rr = []
    for i, c in enumerate(ring_pts):
        T = (ring_pts[min(i + 1, nR - 1)] - ring_pts[max(i - 1, 0)]).normalized()
        s1 = T.cross(Vector((0, 0, 1))).normalized(); s2 = T.cross(s1)
        rr.append([bm.verts.new(c + (s1 * math.cos(2 * math.pi * j / mm) + s2 * math.sin(2 * math.pi * j / mm)) * .034) for j in range(mm)])
    for i in range(nR - 1):
        for j in range(mm):
            bm.faces.new((rr[i][j], rr[i][(j + 1) % mm], rr[i + 1][(j + 1) % mm], rr[i + 1][j]))
    for ring in (rr[0], rr[-1]):
        bm.faces.new(ring[::-1] if ring is rr[0] else ring)
    rb.append(bm)
make("rope", merge(*rb), "gold", parent="chest_fluff", smooth=True)
BC = P(300, 592, -.9)
make("bell", ellipsoid((.075, .07, .07), BC, seg=14, rings=9), "gold", parent="rope", smooth=True)
make("bell_slit", block((.012, .02, .045), BC + Vector((0, -.066, -.025)), bev=0), "nose_dark", parent="bell", smooth=False)
make("bell_ring", cyl_y(.03, .03, BC.y - .03, BC.y + .03, BC.x, BC.z + .07, n=10), "gold", parent="bell")
TC = BC + Vector((0, -.01, -.15))
make("tassel_cap", block((.05, .05, .05), BC + Vector((0, -.02, -.085)), bev=.012), "red_mark", parent="bell", smooth=False)
tas = bmesh.new(); bmesh.ops.create_cone(tas, cap_ends=True, segments=10, radius1=.07, radius2=.03, depth=.15)
bmesh.ops.scale(tas, vec=Vector((1, .6, 1)), verts=tas.verts)
make("tassel", place(tas, TC + Vector((0, -.01, -.0))), "red_mark", parent="bell_ring", smooth=True)

# ======================================================================= PATTES
def paw(name, cx, cy, parent, w=.25, dep=.28):
    base = block((w, dep, .2), (cx, cy, .1), bev=.05, seg=2, taper=(.9, .88), bottom=(1, 1))
    toes = [block((w * .3, dep * .34, .12), (cx + dx, cy - dep * .42, .06), bev=.018, seg=1, taper=(.95, .9)) for dx in (-w * .31, 0, w * .31)]
    make(name, merge(base, *toes), "paw_white", parent=parent, smooth=False)

def leg(name, px, py_top, py_bot, Yd, w, d, brace_py, paw_px, paw_py, par, bw=(.075, .115)):
    a = P(px, py_top, Yd); b = P(px, py_bot, Yd); b.z = .17
    make("leg_" + name, segment(a, b, w, d, taper=(.7, .75), bev=.03, seg=2, up=Vector((0, 1, 0))), "dark_leg", parent=par)
    c = Vector((b.x, b.y, .17 + (P(px, py_bot, Yd).z - .17) * .0 + max(.2, (b.z + a.z) * .0 + P(px, brace_py, Yd).z - .0 - 0.0)))
    c = Vector((b.x, b.y, max(.25, P(px, brace_py, Yd).z)))
    make("bracelet_" + name, ring_on(c, (0, 0, 1), bw[0], bw[1], .09, n=18, bev=.014), "gold", parent="leg_" + name)
    pw = P(paw_px, paw_py, Yd - .06)
    paw("paw_" + name, pw.x, pw.y, "leg_" + name)

leg("front_left", 266, 592, 695, -.55, .17, .17, 662, 258, 735, "chest_fluff")
leg("front_right", 347, 598, 700, -.55, .17, .17, 668, 338, 738, "chest_fluff")
leg("hind_left", 300, 560, 660, .55, .17, .19, 636, 300, 680, "body_core")
leg("hind_right", 405, 520, 645, .55, .24, .24, 635, 407, 685, "body_core", bw=(.085, .125))
make("haunch_right", ellipsoid((.14, .3, .3), P(412, 545, .6), seg=10, rings=7), "dark_leg", parent="body_core", smooth=False)
make("haunch_left", ellipsoid((.14, .3, .3), P(292, 560, .6), seg=10, rings=7), "dark_leg", parent="body_core", smooth=False)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "kitsune_trois_queues.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.60, 0.70, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.1
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground")
_tc = wn.new("ShaderNodeTexCoord"); _sp = wn.new("ShaderNodeSeparateXYZ"); _cr = wn.new("ShaderNodeValToRGB")
wl.new(_tc.outputs["Window"], _sp.inputs[0]) if False else None
_cr.color_ramp.elements[0].position = 0.0; _cr.color_ramp.elements[1].position = 1.0
_cr.color_ramp.elements[0].color = lin(181, 208, 227); _cr.color_ramp.elements[1].color = lin(112, 178, 214)
_gn = wn.new("ShaderNodeNewGeometry"); _sp2 = wn.new("ShaderNodeSeparateXYZ"); _mr = wn.new("ShaderNodeMapRange")
wl.new(_gn.outputs["Incoming"], _sp2.inputs[0]); wl.new(_sp2.outputs["Z"], _mr.inputs[0])
_mr.inputs[1].default_value = -0.12; _mr.inputs[2].default_value = 0.25
wl.new(_mr.outputs[0], _cr.inputs[0]); wl.new(_cr.outputs[0], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=1500); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 50
chk.inputs["Color1"].default_value = lin(108, 116, 142); chk.inputs["Color2"].default_value = lin(128, 138, 162)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.2; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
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
