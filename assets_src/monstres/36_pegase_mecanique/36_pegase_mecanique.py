# Pégase mécanique (36) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 36_pegase_mecanique.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_36_pegase_mecanique")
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
# Caméra déduite de reference.jpg (640x950) : FOV vertical 40°, horizon à y=300 px, vue de face quasi sans lacet.
CAP = dict(res=(640, 950), fov=40, dist=6.2, height=2.3, pitch=7.6, yaw=0.0, shift=(-0.0632, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
CAP["rot"] = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"])))

def PX(px, py, y=0.0):
    """Pixel de la capture -> point monde sur le plan y=const (pose mesurée directement sur reference.jpg)."""
    Wp, Hp = CAP["res"]; f = (Hp / 2) / math.tan(math.radians(CAP["fov"]) / 2)
    d = (px - Wp / 2 + CAP["shift"][0] * Hp) / f; u = (Hp / 2 - py + CAP["shift"][1] * Hp) / f
    dr = CAP["rot"].to_matrix() @ Vector((d, u, -1)).normalized()
    t = (y - CAP["loc"].y) / dr.y
    return CAP["loc"] + dr * t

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


# ======================================================================= aides : modélisation en pixels de la capture
S = 210.0   # px par mètre à la distance du monstre (envergure 3.0 m ~ 630 px)

def ico(rx, ry, rz, loc, sub=2):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bmesh.ops.scale(bm, vec=Vector((rx, ry, rz)), verts=bm.verts)
    return place(bm, loc)

def ico_px(cx, cy, rxp, rzp, ry, y=0.0, sub=2):
    return ico(rxp / S, ry, rzp / S, PX(cx, cy, y), sub)

def pg(pts, yf, yb=None, bev=.0, seg=1, tilt=0.0):
    """Prisme convexe d'un polygone (pixels) entre les profondeurs yf (avant) et yb (arrière).
    tilt : dérive de profondeur par pixel vertical (panneau incliné, face vers le bas)."""
    yb = yf + .04 if yb is None else yb
    ym = sum(p[1] for p in pts) / len(pts)
    P = [PX(x, y, yf + tilt * (y - ym)) for (x, y) in pts] + [PX(x, y, yb + tilt * (y - ym)) for x, y in pts]
    return hull(P, bev=bev, seg=seg)

def rod(a, b, w, ya=0.0, yb=None, mat="gold", bev=.008):
    """Tige dorée entre deux pixels."""
    yb = ya if yb is None else yb
    A, B = PX(a[0], a[1], ya), PX(b[0], b[1], yb)
    return segment(A, B, w / S, w / S * .85, bev=bev, seg=1, up=Vector((0, -1, 0)), ext=(w / S * .5, w / S * .5))

def hub(cx, cy, rp, y=0.0, th=.07, n=8):
    c = PX(cx, cy, y)
    return cyl_y(rp / S, rp / S, y - th / 2, y + th / 2, c.x, c.z, n=n, bev=.012, seg=1)

def ring_px(cx, cy, rin, rout, y, th=.05, n=16):
    c = PX(cx, cy, y)
    return annulus_y(rin / S, rout / S, y - th / 2, y + th / 2, c.x, c.z, n=n, bev=.008, seg=1)

WH, GR, BK, VS, GD = "white_plate", "grey_shade", "black_navy", "visor_dark", "gold"

# ======================================================================= CORPS : torse (haut gris-blanc, bas noir), bassin
def torso_hull(tf, d0=-.12, d1=.10):
    pts = [(x, y, d0) for x, y in tf] + [(x + (4 if x < 375 else -4), y, d1) for x, y in tf]
    return hull([PX(*p) for p in pts], bev=.015, seg=2)
make("torso_chest", torso_hull([(338, 378), (410, 376), (335, 398), (413, 400), (338, 404), (412, 404)]), WH)
make("torso", torso_hull([(338, 402), (413, 402), (350, 420), (406, 424), (366, 438), (392, 441)], -.125, .10), BK, parent="torso_chest")
make("hips", ico_px(405, 452, 16, 14, .10, .0, sub=1), BK, parent="torso_chest")

# ceinture dorée (tiges) sous le poitrail, qui remonte à droite
make("belt", merge(rod((362, 433), (373, 443), 8, -.15, -.17), rod((373, 443), (386, 444), 8, -.17, -.16),
                   rod((386, 444), (399, 438), 8, -.16, -.15), rod((399, 438), (410, 426), 8, -.15, -.14),
                   rod((410, 426), (415, 413), 8, -.14, -.13)), GD, parent="torso_chest")

# ======================================================================= COU + COLLIER + TÊTE (crête grise haute, plaque blanche à gauche)
make("neck", ico_px(368, 368, 28, 9, .09, .0, sub=1), WH, parent="torso_chest")
make("neck_collar", merge(rod((333, 357), (340, 370), 8, -.12, -.14), rod((340, 370), (355, 377), 8, -.14, -.17),
                          rod((355, 377), (375, 375), 8, -.17, -.17), rod((375, 375), (392, 366), 8, -.17, -.15),
                          rod((392, 366), (408, 374), 7, -.15, -.13), rod((408, 374), (411, 394), 6, -.13, -.13),
                          rod((411, 394), (413, 414), 6, -.13, -.13)), GD, parent="neck")
make("head_brow", merge(rod((362, 335), (380, 328), 8, -.1, -.1), rod((380, 328), (397, 330), 8, -.1, -.1)), GD, parent="neck")

make("head_plate", pg([(340, 272), (352, 272), (362, 300), (372, 325), (376, 346), (369, 368), (356, 371), (346, 352), (340, 320), (340, 290)], -.06, .04, bev=.008), WH, parent="neck")
face_pts = [(360, 334, -.08), (398, 337, -.10), (410, 365, -.12), (404, 386, -.16), (386, 396, -.18), (368, 372, -.12), (356, 352, -.08),
            (362, 336, .04), (398, 339, .04), (408, 365, .04), (402, 386, .04), (386, 394, .04), (370, 372, .04), (358, 352, .04)]
make("head_face", hull([PX(*p) for p in face_pts], bev=.008, seg=1), WH, parent="head_plate")
make("face_shade", pg([(392, 352), (409, 366), (404, 385), (394, 380)], -.17, -.13, bev=.004), GR, parent="head_face", smooth=False)
make("crest", pg([(360, 272), (368, 260), (380, 278), (393, 300), (398, 315), (390, 330), (378, 328), (368, 320), (360, 300)], .03, .11, bev=.01, tilt=.004), GR, parent="head_plate")
make("crest_feather_R", pg([(400, 303), (407, 305), (404, 322), (392, 336), (388, 332)], -.02, .04, bev=.004), WH, parent="head_plate")
make("visor_mark_a", pg([(341, 285), (345, 285), (347, 305), (343, 302)], -.075, -.06, bev=.002), VS, parent="head_plate", smooth=False)
make("visor_mark_b", pg([(357, 336), (366, 335), (368, 345), (359, 346)], -.12, -.105, bev=.002), VS, parent="head_face", smooth=False)
make("visor_mark_c", pg([(354, 313), (364, 316), (366, 326), (358, 322)], -.08, -.065, bev=.002), VS, parent="head_plate", smooth=False)
make("nose_dark", ico_px(390, 399, 10, 6, .05, -.2, sub=1), VS, parent="head_face")

# ======================================================================= ÉPAULIÈRES noires + moyeux dorés
make("shoulder_pad_L", pg([(332, 330), (347, 327), (351, 368), (340, 358)], -.07, .03, bev=.008), BK, parent="torso_chest")
make("shoulder_pad_R", pg([(398, 350), (412, 356), (430, 385), (433, 391), (418, 384), (405, 372), (398, 360)], -.05, .05, bev=.01), BK, parent="torso_chest")
make("shoulder_hub_L", hub(322, 342, 13, -.09, n=8), GD, parent="shoulder_pad_L")
make("shoulder_hub_R", hub(418, 346, 14, -.09, n=8), GD, parent="shoulder_pad_R")

# ======================================================================= AILE GAUCHE (côté gauche de l'image)
make("wing_shadow_L", pg([(210, 312), (262, 321), (322, 340), (300, 348), (240, 335), (205, 322)], .03, .07, bev=.003), BK, parent="shoulder_hub_L", smooth=False)
make("arm_L", rod((322, 342), (245, 320), 10, -.07, -.07), GD, parent="shoulder_hub_L")
make("arm_L_b", rod((321, 348), (232, 327), 7, -.03, -.03), GD, parent="shoulder_hub_L")
make("elbow_L", hub(243, 322, 15, -.09, th=.08, n=8), GD, parent="arm_L")
make("elbow_L_ring", ring_px(243, 322, 8, 12, -.135, th=.02, n=8), VS, parent="elbow_L")
make("elbow_L_core", hub(243, 322, 7, -.15, th=.03, n=6), GD, parent="elbow_L")
make("wing_mid_L", pg([(96, 308), (110, 300), (160, 292), (215, 305), (240, 322), (200, 316), (160, 341), (116, 331)], .035, .07, bev=.004, tilt=.0018), WH, parent="elbow_L")
make("wing_top_L", pg([(64, 251), (127, 262), (185, 276), (255, 304), (252, 320), (200, 311), (150, 297), (100, 281), (72, 264)], -.02, .02, bev=.004), WH, parent="elbow_L")
make("wing_black_L", pg([(185, 277), (198, 271), (238, 283), (258, 299), (248, 309), (222, 302), (203, 295), (190, 284)], -.055, -.025, bev=.004), BK, parent="wing_top_L")
make("wing_low_L", pg([(162, 353), (190, 342), (223, 336), (283, 349), (297, 353), (250, 369), (217, 371), (190, 361)], -.05, -.02, bev=.004, tilt=.0006), WH, parent="elbow_L")
make("wing_tip_L", pg([(64, 251), (84, 255), (76, 271), (67, 263)], -.045, -.01, bev=.003), GD, parent="wing_top_L")

# ======================================================================= AILE DROITE (cadrée : sort de l'image à droite)
make("arm_R", rod((418, 346), (500, 311), 10, -.08, -.08), GD, parent="shoulder_hub_R")
make("arm_R_low", rod((418, 352), (560, 337), 8, -.04, -.04), GD, parent="shoulder_hub_R")
make("elbow_R", hub(500, 311, 18, -.1, th=.09, n=8), GD, parent="arm_R")
make("elbow_R_ring", ring_px(500, 311, 9, 13, -.15, th=.02, n=8), VS, parent="elbow_R")
make("elbow_R_core", hub(500, 311, 7, -.165, th=.03, n=6), GD, parent="elbow_R")
make("post_R", hub(498, 338, 9, -.06, th=.07, n=8), GD, parent="arm_R_low")
make("ball_R", ico_px(560, 337, 12, 12, .06, -.04, sub=1), GD, parent="arm_R_low")
make("wing_mid_R", pg([(440, 348), (470, 340), (560, 345), (640, 352), (700, 354), (700, 384), (610, 378), (520, 362), (470, 366)], .035, .07, bev=.004, tilt=.0018), WH, parent="elbow_R")
make("wing_top_R", pg([(520, 290), (570, 281), (640, 278), (700, 276), (700, 332), (640, 331), (560, 323), (520, 316)], -.02, .02, bev=.004), WH, parent="elbow_R")
make("wing_black_R", pg([(498, 294), (520, 287), (568, 281), (560, 293), (540, 304), (520, 309), (503, 299)], -.055, -.025, bev=.004), BK, parent="wing_top_R")
make("wing_low_R", pg([(513, 343), (560, 340), (620, 372), (640, 388), (622, 392), (570, 382), (530, 366)], -.05, -.02, bev=.004), WH, parent="elbow_R")
make("wing_under_dark_R", merge(pg([(437, 350), (462, 346), (452, 372)], -.02, .02, bev=.004), pg([(458, 350), (482, 346), (476, 368), (462, 364)], -.02, .02, bev=.004)), BK, parent="elbow_R")

# ======================================================================= QUEUE : plumes blanches et noires, pointe dorée
make("tail_black", pg([(395, 450), (405, 445), (420, 430), (426, 430), (431, 445), (428, 460), (412, 468), (401, 480), (397, 466)], -.02, .06, bev=.008), BK, parent="hips")
make("tail_white_R1", pg([(416, 432), (428, 430), (437, 443), (425, 440)], -.03, .04, bev=.004), WH, parent="hips")
make("tail_white_R2", pg([(410, 452), (420, 456), (432, 475), (438, 490), (428, 488), (415, 470), (408, 456)], -.03, .04, bev=.005), WH, parent="hips")
make("tail_white_C", pg([(402, 455), (408, 460), (412, 480), (414, 500), (404, 518), (396, 510), (392, 490), (398, 470)], -.08, -.03, bev=.005), WH, parent="hips")
make("tail_white_L", pg([(375, 450), (392, 452), (395, 478), (380, 482), (378, 470)], -.06, -.01, bev=.005), WH, parent="hips")
make("tail_tip", pg([(378, 483), (398, 484), (400, 497), (385, 500), (379, 495)], -.1, -.06, bev=.006), BK, parent="hips")
make("tail_tip_rim", pg([(380, 496), (400, 495), (397, 502), (383, 502)], -.11, -.09, bev=.003), GD, parent="hips")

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "36_pegase_mecanique.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W"); world.use_nodes = True
wn = world.node_tree.nodes; wl = world.node_tree.links
bgn = wn["Background"]; bgn.inputs[0].default_value = (0.86, 0.86, 0.9, 1); bgn.inputs[1].default_value = 1.1
# ciel dégradé vu seulement par la caméra
sky = wn.new("ShaderNodeBackground")
tc_ = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc_.outputs["Window"], sep.inputs[0])
mp = wn.new("ShaderNodeMapRange"); mp.inputs[1].default_value = 0.0; mp.inputs[2].default_value = 1.0
mp.inputs[3].default_value = 1.0; mp.inputs[4].default_value = 0.0
wl.new(sep.outputs["Y"], mp.inputs[0]); wl.new(mp.outputs[0], ramp.inputs[0])
ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = (0.19, 0.51, 0.75, 1)   # haut du cadre
ramp.color_ramp.elements[1].position = 0.33; ramp.color_ramp.elements[1].color = (0.45, 0.67, 0.80, 1)  # horizon
wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(bgn.outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=900); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 420
chk.inputs["Color1"].default_value = (.085, .095, .165, 1); chk.inputs["Color2"].default_value = (.105, .115, .185, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .95
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
GROUND_Z = float(os.environ.get("GROUND_Z", "0.8"))
ground.location.z = GROUND_Z - (center.z if False else 0)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.4; sun.color = (1.0, .97, .94); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(38), math.radians(0), math.radians(28))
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
