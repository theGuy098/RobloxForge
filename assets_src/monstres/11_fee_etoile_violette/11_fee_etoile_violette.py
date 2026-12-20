# Fée étoile violette (11) — modélisation fidèle à reference.jpg, en bmesh. Les pièces sont posées en pixels de la capture (fonction P).
# Usage : blender --background --python 11_fee_etoile_violette.py -- <dossier_fiche> <dossier_sortie> [vues]
#   vues : capture, face, profil, dessus, trois_quarts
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
coll = bpy.data.collections.new("monster_11_fee_etoile_violette")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba({"body_dark": "#22134A", "horn_pale": "#B494D6"}.get(c["id"], c["hex"]))  # écart au spec : violet nuit plus sombre/saturé comme la capture
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "metal":
        b.inputs["Metallic"].default_value = .35; b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = .12
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = (.55 if c["id"] == "visor_glow" else 1.0)   # 1.0 : couleur affichée = hex de la palette (vue Standard)
    if "Specular IOR Level" in b.inputs: b.inputs["Specular IOR Level"].default_value = .18 if c["finish"] == "matte" else .4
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
    if junk: bmesh.ops.delete(bm, geom=junk, context="VERTS")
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

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    center = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-center, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ids = list(mats) if isinstance(mats, (tuple, list)) else [mats]
    for i in ids: me.materials.append(M[i])
    if mat_fn:
        for p in me.polygons: p.material_index = mat_fn(p, p.center + center)
    if smooth:
        me.shade_smooth(); me.set_sharp_from_angle(angle=SMOOTH_ANGLE)
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= caméra de la capture (640x950)
# horizon à y=312 px -> pitch = atan((475-312)/f) ; la scène est posée en pixels via P(px, py, dz)
RES = (640, 950); FOV = 40.0
FPX = (RES[1] / 2) / math.tan(math.radians(FOV / 2))
CAP = dict(res=RES, fov=FOV, pitch=7.0, shift=(0.0, 0.0))
D0 = 6.4
_R = Euler((math.radians(90 - CAP["pitch"]), 0, 0)).to_matrix()
FWD, RGT, UPV = _R @ Vector((0, 0, -1)), _R @ Vector((1, 0, 0)), _R @ Vector((0, 1, 0))
CAP["loc"] = Vector((0, 0, 1.9)) - FWD * D0 + Vector((0, 0, 0))
CAP["yaw"] = 0.0

def P(px, py, dz=0.0):
    """pixel de la capture -> point monde, à la profondeur D0+dz (dz<0 : plus près de la caméra)."""
    d = D0 + dz
    return CAP["loc"] + FWD * d + RGT * ((px - RES[0] / 2) / FPX * d) + UPV * (-(py - RES[1] / 2) / FPX * d)

def PP(poly, dz=0.0): return [P(x, y, dz) for x, y in poly]
def MPX(px): return px * D0 / FPX      # px -> mètres à la profondeur D0

def pris(poly, dz, front=.05, back=.05, bev=0.0, apex=None, ridge=True):
    """Pièce facettée à partir d'un polygone en pixels (enveloppe convexe) : face avant bombée suivant une arête de faîte."""
    pts = PP(poly, dz) + [P(x, y, dz + back) for x, y in poly]
    if ridge:
        best = max(((a, b) for a in range(len(poly)) for b in range(len(poly))), key=lambda ab: (Vector(poly[ab[0]]) - Vector(poly[ab[1]])).length)
        a, b = Vector(poly[best[0]]), Vector(poly[best[1]])
        for t in (.2, .8):
            q = a.lerp(b, t); pts.append(P(q.x, q.y, dz - front)); pts.append(P(q.x, q.y, dz + back * 1.4))
    else:
        c = sum((Vector(p) for p in poly), Vector((0, 0))) / len(poly)
        pts.append(P(c.x, c.y, dz - front)); pts.append(P(c.x, c.y, dz + back * 1.4))
    return hull(pts, bev=bev, seg=1)

def star3(c, rx, ry, dz, th=.03, rot=0.0, inner=.26):
    bm = bmesh.new(); ring = []
    ca, sa = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    for i in range(8):
        a = math.pi / 4 * i
        r = 1.0 if i % 2 == 0 else inner * 1.5
        x, y = rx * math.cos(a) * r, ry * math.sin(a) * r
        ring.append(bm.verts.new(P(c[0] + x * ca - y * sa, c[1] + x * sa + y * ca, dz)))
    cv = bm.verts.new(P(c[0], c[1], dz - th))
    for i in range(8): bm.faces.new((cv, ring[i], ring[(i + 1) % 8]))
    bm.faces.new(ring[::-1])
    return bm

def gem(c, r, dz=-.06): return sphere((r, r, r), P(c[0], c[1], dz), seg=8, rings=5)

def trim(a, b, w, dz, d=.015): return segment(P(a[0], a[1], dz), P(b[0], b[1], dz), w, d, bev=.004, seg=1, up=Vector((0, 1, 0)))

BD, AP, HP, WP, WD, GO, VG, GB, HN, CC = ("body_dark", "armor_purple", "helmet_purple", "wing_purple", "wing_dark",
                                           "gold", "visor_glow", "gem_blue", "horn_pale", "cream_cuff")

# ======================================================================= TRONC, COU, BASSIN
make("torso_core", merge(
    segment(P(292, 392), P(296, 478), MPX(74), MPX(46), taper=(.82, .85), bev=.03, up=Vector((0, 1, 0))),
    sphere((MPX(40), MPX(26), MPX(30)), P(293, 485), seg=10, rings=7)), BD)
make("neck", segment(P(289, 374), P(291, 335), MPX(40), MPX(34), bev=.02, up=Vector((0, 1, 0))), BD, parent="torso_core")
make("chest_plate", pris([(252, 380), (336, 388), (322, 440), (270, 452)], -.12, front=.07, back=.10, bev=.01), AP, parent="torso_core")
make("star_chest", star3((266, 408), 36, 46, -.22, th=.05, inner=.3), GO, parent="chest_plate", smooth=False)
make("chest_gem", gem((268, 400), .028, -.27), GB, parent="chest_plate", smooth=False)
make("hip_core", merge(segment(P(293, 462), P(297, 512), MPX(86), MPX(54), taper=(.8, .8), bev=.03, up=Vector((0, 1, 0)))), BD, parent="torso_core")
make("belt_armor", pris([(276, 452), (338, 454), (342, 470), (282, 472)], -.14, front=.05, back=.06), AP, parent="hip_core")
make("waist_gold", pris([(288, 468), (334, 470), (343, 494), (298, 509), (278, 490)], -.17, front=.04, back=.05, bev=.004), GO, parent="hip_core", smooth=False)
make("hip_fin_l", pris([(222, 452), (250, 440), (258, 482), (230, 470)], -.02, front=.04, back=.05), HP, parent="hip_core")
make("hip_fin_gold_l", pris([(224, 452), (238, 448), (236, 466)], -.07, front=.02, back=.02, ridge=False), GO, parent="hip_fin_l", smooth=False)
make("hip_fin_r", pris([(334, 497), (352, 502), (378, 540), (344, 513)], .05, front=.03, back=.04), WD, parent="hip_core")

# ======================================================================= ÉPAULES / COLLIER
make("shoulder_pad_l", merge(
    pris([(212, 360), (255, 345), (284, 368), (282, 400), (238, 402), (214, 380)], -.06, front=.06, back=.10, bev=.01),
    pris([(228, 345), (262, 338), (282, 358), (252, 366)], -.14, front=.05, back=.04, bev=.008)), AP, parent="torso_core")
make("shoulder_pad_r", merge(
    pris([(284, 366), (336, 363), (378, 394), (338, 399), (286, 399)], -.07, front=.06, back=.10, bev=.01),
    pris([(300, 365), (348, 366), (368, 386), (312, 380)], -.15, front=.03, back=.03)), AP, parent="torso_core")
make("collar", pris([(272, 368), (310, 370), (302, 384), (280, 384)], -.1, front=.03, back=.03), HP, parent="torso_core")

# ======================================================================= TÊTE : casque sombre, visage losange ambre, crête, deux cornes
make("head_core", pris([(262, 302), (290, 284), (319, 300), (323, 336), (293, 358), (263, 335)], -.05, front=.045, back=.10, ridge=False, bev=.006), HP, parent="neck")
make("visor_frame", pris([(291, 286), (314, 320), (287, 351), (262, 322)], -.14, front=.05, back=.05, ridge=False, bev=.004), BD, parent="head_core")
make("visor_face", pris([(290, 297), (303, 319), (288, 341), (275, 322)], -.2, front=.04, back=.04, ridge=False), VG, parent="visor_frame", smooth=False)
make("crest", pris([(291, 294), (327, 254), (336, 302), (326, 332), (308, 316)], -.07, front=.04, back=.07, ridge=True, bev=.004), HP, parent="head_core")
make("horn_r", pris([(326, 300), (334, 326), (350, 312), (363, 284)], .0, front=.03, back=.03, ridge=False), HN, parent="head_core", smooth=False)
make("horn_l", pris([(252, 306), (256, 328), (273, 314), (282, 276)], .02, front=.03, back=.03, ridge=False), HN, parent="head_core", smooth=False)

# ======================================================================= BRAS GAUCHE (côté gauche de l'image) : main ouverte, paume vers le haut
a_sh, a_el, a_wr = (238, 390), (190, 435), (142, 448)
make("arm_upper_l", segment(P(*a_sh), P(*a_el), MPX(46), MPX(40), taper=(.9, .9), bev=.06, seg=3, up=Vector((0, 1, 0)), ext=(.02, .03)), BD, parent="torso_core")
make("elbow_gold_l", ring_on(P(186, 435), (P(*a_wr) - P(*a_sh)).normalized(), MPX(21), MPX(25), MPX(34), n=8), GO, parent="arm_upper_l", smooth=False)
make("forearm_l", segment(P(*a_el), P(*a_wr), MPX(40), MPX(34), taper=(.85, .8), bev=.055, seg=3, up=Vector((0, 1, 0)), ext=(0, .02)), BD, parent="arm_upper_l")
make("palm_l", segment(P(145, 447), P(103, 459), MPX(28), MPX(20), taper=(.9, .8), bev=.02, up=Vector((0, 1, 0))), BD, parent="forearm_l")
fl = [segment(P(105, 457), P(*t), MPX(14), MPX(12), taper=(.7, .7), bev=.015, seg=1, up=Vector((0, 1, 0)))
      for t in ((76, 467), (80, 458), (84, 449))]
fl.append(segment(P(128, 444), P(108, 428), MPX(12), MPX(10), taper=(.7, .7), bev=.01, seg=1, up=Vector((0, 1, 0))))
make("fingers_l", merge(*fl), BD, parent="palm_l")

# ======================================================================= BRAS DROIT : bras en avant, poing
b_sh, b_el, b_wr = (348, 400), (374, 447), (395, 486)
make("arm_upper_r", segment(P(*b_sh), P(b_el[0], b_el[1], -.08), MPX(46), MPX(40), taper=(.9, .9), bev=.06, seg=3, up=Vector((0, 1, 0)), ext=(.02, .03)), BD, parent="torso_core")
make("elbow_gold_r", ring_on(P(372, 446, -.1), (P(*b_el, -.08) - P(*b_sh)).normalized(), MPX(21), MPX(25), MPX(32), n=8), GO, parent="arm_upper_r", smooth=False)
make("forearm_r", segment(P(b_el[0], b_el[1], -.1), P(b_wr[0], b_wr[1], -.3), MPX(38), MPX(34), taper=(.85, .8), bev=.055, seg=3, up=Vector((0, 1, 0))), BD, parent="arm_upper_r")
make("fist_r", merge(ovoid(P(394, 480, -.3), P(409, 497, -.34), MPX(16), MPX(14)),
                      segment(P(412, 480, -.34), P(402, 490, -.34), MPX(10), MPX(9), bev=.01, seg=1, up=Vector((0, 1, 0)))), BD, parent="forearm_r")

# ======================================================================= JAMBES : cuisses, anneaux crème aux genoux, tibias effilés, pointes de traîne
make("thigh_l", segment(P(246, 474), P(250, 536), MPX(52), MPX(46), taper=(.92, .92), bev=.07, seg=3, up=Vector((0, 1, 0)), ext=(.02, 0)), BD, parent="hip_core")
make("knee_cuff_l", ring_on(P(250, 534), (P(262, 575) - P(250, 520)).normalized(), MPX(21), MPX(32), MPX(22), n=8), CC, parent="thigh_l", smooth=False)
make("shin_l", pris([(237, 530), (272, 520), (279, 562), (288, 595), (257, 572)], -.01, front=.03, back=.05, ridge=True, bev=.004), WD, parent="thigh_l")
make("shin_gold_l", pris([(234, 540), (247, 548), (241, 562)], -.07, front=.02, back=.02, ridge=False), GO, parent="shin_l", smooth=False)
make("thigh_r", segment(P(305, 506), P(322, 566), MPX(54), MPX(48), taper=(.92, .92), bev=.07, seg=3, up=Vector((0, 1, 0)), ext=(.02, 0)), BD, parent="hip_core")
make("knee_cuff_r", ring_on(P(331, 561), (P(348, 640) - P(322, 540)).normalized(), MPX(22), MPX(33), MPX(26), n=8), CC, parent="thigh_r", smooth=False)
make("shin_r", pris([(323, 566), (361, 560), (362, 612), (349, 652), (329, 614)], -.01, front=.03, back=.05, ridge=True, bev=.004), BD, parent="thigh_r")
make("trail_spike_a", pris([(293, 582), (316, 572), (340, 604), (337, 699)], .03, front=.03, back=.05, ridge=False), WP, parent="shin_r")
make("trail_gold_a", pris([(305, 596), (321, 592), (335, 626), (322, 640)], -.02, front=.02, back=.02, ridge=False), GO, parent="trail_spike_a", smooth=False)
make("trail_spike_b", pris([(358, 592), (382, 588), (400, 640), (419, 711), (366, 636)], .05, front=.03, back=.05, ridge=False), WP, parent="shin_r")
make("trail_gold_b", pris([(365, 606), (378, 604), (386, 632)], -.0, front=.02, back=.02, ridge=False), GO, parent="trail_spike_b", smooth=False)

# ======================================================================= AILES (3 par côté) : losanges facettés, liseré doré, étoile, gemmes
def wing(name, poly, dz, line, star, srx, sry, mat=WP, rot=0, gems=(), th=.09):
    fr = .03
    make(name, pris(poly, dz, front=fr, back=.05), mat, parent="torso_core", smooth=False)
    make(name + "_trim", trim(line[0], line[1], .016, dz - fr - .004), GO, parent=name, smooth=False)
    a, b = Vector(line[0]), Vector(line[1]); d = (b - a).normalized(); nrm = Vector((-d.y, d.x)) * 14
    if nrm.y < 0: nrm = -nrm
    make(name + "_line2", trim(a.lerp(b, .3) + nrm, a.lerp(b, .8) + nrm, .008, dz - fr * .8), HN, parent=name, smooth=False)
    make(name + "_star", star3(star, srx, sry, dz - fr - .002, th=.016, rot=rot, inner=.3), GO, parent=name, smooth=False)
    for i, g in enumerate(gems): make(name + "_gem%d" % i, gem(g, .024, dz - fr - .004), GB, parent=name, smooth=False)

wing("wing_up_l", [(96, 208), (230, 262), (263, 350), (212, 330), (150, 300), (118, 250)], .5, ((108, 236), (218, 327)), (178, 292), 30, 30, rot=40, gems=((124, 252),))
make("wing_plate_l", pris([(226, 266), (268, 340), (258, 352), (222, 300)], .35, front=.008, back=.03, ridge=False), WD, parent="torso_core", smooth=False)
wing("wing_mid_l", [(88, 355), (225, 352), (264, 386), (196, 419), (150, 418), (128, 394)], .42, ((92, 358), (218, 391)), (160, 374), 34, 26, rot=14, gems=((110, 362),))
wing("wing_low_l", [(128, 512), (190, 462), (224, 468), (216, 492), (152, 515)], .3, ((136, 506), (205, 475)), (198, 474), 30, 20, mat=WD, rot=-25, gems=((156, 489),))
wing("wing_up_r", [(637, 238), (440, 288), (395, 364), (533, 357)], .62, ((412, 349), (614, 262)), (481, 318), 42, 30, rot=-14, gems=((553, 288), (592, 270)))
make("wing_plate_r", pris([(348, 332), (440, 288), (425, 322), (395, 366), (376, 378)], .3, front=.008, back=.03, ridge=False), WD, parent="torso_core", smooth=False)
wing("wing_mid_r", [(385, 368), (640, 387), (638, 398), (515, 457), (390, 385)], .5, ((444, 421), (626, 402)), (493, 410), 36, 26, rot=-5, gems=((552, 410), (600, 404)))
wing("wing_low_r", [(392, 452), (428, 466), (553, 578), (410, 508)], .36, ((420, 494), (512, 540)), (440, 506), 28, 24, mat=WD, rot=34, gems=((500, 533),))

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "fee_etoile_violette.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.40, 0.42, 0.66, 1); wn["Background"].inputs[1].default_value = .7
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Window"], sep.inputs[0]); wl.new(sep.outputs["Y"], ramp.inputs[0]); wl.new(ramp.outputs[0], sky.inputs[0])
ramp.color_ramp.elements[0].position = .66; ramp.color_ramp.elements[0].color = (.40, .50, .62, 1)
ramp.color_ramp.elements[1].position = 1.0; ramp.color_ramp.elements[1].color = (.15, .45, .70, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=3000); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 1800
chk.inputs["Color1"].default_value = (.125, .135, .20, 1); chk.inputs["Color2"].default_value = (.165, .175, .245, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
ground.location = (0, 0, -.5); ground.rotation_euler = (0, 0, math.radians(32))
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 4.2; sun.color = (1.0, .95, .9); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(28), math.radians(8), math.radians(-20))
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
ground.hide_render = True
for name, pos in views.items():
    if name not in only: continue
    cam = bpy.data.cameras.new("cam_" + name); cam.type = "ORTHO"; cam.ortho_scale = size * 1.15
    co = bpy.data.objects.new("cam_" + name, cam); co.location = center + pos
    scene.collection.objects.link(co)
    tr = co.constraints.new("TRACK_TO"); tr.target = tgt; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
    shoot(name, co, (640, 640))
print("rendu OK", out_dir)
