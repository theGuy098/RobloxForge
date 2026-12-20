# Ours polaire croissant de lune (32) - modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 32_ours_polaire_lune.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
#   vues : capture (même cadrage que reference.jpg), face, profil, dessus, trois_quarts
import bpy, bmesh, sys, os, json, math, random
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_32_ours_polaire_lune")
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
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert) and g.is_valid})
    junk += [v for v in bm.verts if not v.link_faces and v not in junk]
    junk = list({v for v in junk if v.is_valid})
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
ZS = 0.88
SMOOTH_ANGLE = math.radians(32)   # biseaux lissés, grandes faces nettes (rendu « Roblox »)

def make(name, bm, mats, split=False, parent=None, smooth=True, mat_fn=None, zs=None):
    """mats = id palette ; (gauche, droite) + split=True : coupe nette en x=0 (gauche = noir)."""
    for v in bm.verts: v.co.z *= (ZS if zs is None else zs)       # tassement vertical global (le spec est trop élancé)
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

# ======================================================================= caméra de la capture (640x950)
CAP = dict(res=(640, 950), fov=36, dist=6.2, height=1.55, pitch=6.6, yaw=30.0, shift=(-0.08, -0.03))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
_cr = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()
CAM_R, CAM_U, CAM_F = _cr @ Vector((1, 0, 0)), _cr @ Vector((0, 1, 0)), _cr @ Vector((0, 0, -1))

def px_ray(px, py):
    """Rayon (origine, direction) de la caméra de capture passant par le pixel (px, py) de reference.jpg."""
    W, H = CAP["res"]; F = (H / 2) / math.tan(math.radians(CAP["fov"]) / 2)
    xc = (px - (W / 2 - CAP["shift"][0] * H)) / F
    yc = -(py - (H / 2 + CAP["shift"][1] * H)) / F
    return CAP["loc"], (CAM_F + CAM_R * xc + CAM_U * yc).normalized()

def px_hit(target, px, py):
    o, d = px_ray(px, py)
    loc, nor, _, _ = BVH[target].ray_cast(o, d)
    return loc, nor

def vein(name, target, pts_px, mat, w=.03, parent=None, sub=4):
    """Bande lumineuse : suite de pixels de la capture projetée sur `target`."""
    dense = []
    for a_, b_ in zip(pts_px, pts_px[1:]):
        for t_ in range(sub): dense.append((a_[0] + (b_[0] - a_[0]) * t_ / sub, a_[1] + (b_[1] - a_[1]) * t_ / sub))
    dense.append(pts_px[-1]); hits = []
    for (px, py) in dense:
        loc, nor = px_hit(target, px, py)
        if loc is None: print("hors cible", name, (px, py)); continue
        hits.append((loc + nor * .006, nor))
    parts = []
    for (a, na), (b, nb) in zip(hits, hits[1:]):
        n = (na + nb).normalized(); t = b - a; L = t.length
        if L < 1e-4: continue
        t.normalize(); s = n.cross(t).normalized()
        R = Matrix((s, n, t)).transposed()
        bm = block((w, .012, L + w * .9), bev=0)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, R))
    if parts: make(name, merge(*parts), mat, parent=parent or target, smooth=False, zs=1.0)

def decal(name, target, poly_px, mat, parent=None, th=.012):
    """Décor plat : polygone en pixels de la capture, projeté sur `target`, extrudé selon la normale."""
    pts = []; nsum = Vector()
    for (px, py) in poly_px:
        loc, nor = px_hit(target, px, py)
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); nsum += nor
    if len(pts) < 3: return
    n = nsum.normalized()
    make(name, hull([p - n * .01 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False, zs=1.0)

def polydecal(name, target, poly_px, mat, parent=None, th=.012):
    """Décor concave (croissant) : triangulé en éventail de petits hulls."""
    pts = []
    for (px, py) in poly_px:
        loc, nor = px_hit(target, px, py)
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append((loc, nor))
    if len(pts) < len(poly_px): print('croissant incomplet'); return
    bm = bmesh.new()
    top = [bm.verts.new(p + n * th) for p, n in pts]; bot = [bm.verts.new(p - n * .01) for p, n in pts]
    k = len(pts)
    # croissant = ruban : première moitié = arc extérieur, seconde = arc intérieur (inversé)
    h = k // 2
    for i in range(h - 1):
        for L_ in (top, bot):
            pass
        quad_t = (top[i], top[i + 1], top[k - 2 - i], top[k - 1 - i])
        quad_b = (bot[i], bot[i + 1], bot[k - 2 - i], bot[k - 1 - i])
        try:
            bm.faces.new(quad_t); bm.faces.new(quad_b[::-1])
            for j in range(4):
                bm.faces.new((quad_t[j], quad_t[(j + 1) % 4], quad_b[(j + 1) % 4], quad_b[j]))
        except ValueError: pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    make(name, bm, mat, parent=parent or target, smooth=False, zs=1.0)

def pxpt(px, py, d):
    o, dr = px_ray(px, py); return o + dr * d

def gdist(px, py):
    o, dr = px_ray(px, py); return (-o.z) / dr.z

def pxhull(name, pts, d, depth, shrink=.8, bev=.05, seg=2, mat="fur_white", parent=None, back_d=None, jit=0.0, seed=1, ground=False):
    """Volume extrudé depuis la capture : contour en pixels placé à la distance `d` de la caméra (face avant),
    et contour arrière à d+depth ramené vers son centre (volume arrondi). Garantit la silhouette fidèle."""
    fr = [pxpt(x, y, d) for x, y in pts]
    bk = [pxpt(x, y, d + depth) for x, y in pts]
    c = sum(bk, Vector()) / len(bk)
    bk = [c + (p - c) * shrink for p in bk]
    rnd = random.Random(seed)
    allp = [p + Vector((rnd.uniform(-jit, jit), rnd.uniform(-jit, jit), rnd.uniform(-jit, jit))) for p in fr + bk]
    if ground: allp = [Vector((p.x, p.y, max(p.z, 0.0))) for p in allp]   # pose à plat sur le sol
    bmh = hull(allp, bev=bev, seg=seg)
    return make(name, bmh, mat, parent=parent, zs=1.0)

def pxcone(base, tip, db, dt, r, n=8):
    b = pxpt(base[0], base[1], db); t = pxpt(tip[0], tip[1], dt)
    return cone(b, t, r, r * .12, n=n)

# ======================================================================= helpers de forme
def ico(c, r, sub=1, rot=(0, 0, 0), jit=0.0, seed=1):
    """Icosphère facettée déformée : rayons r=(rx,ry,rz), rotation, léger bruit."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    rnd = random.Random(seed)
    for v in bm.verts:
        v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2])) * (1 + rnd.uniform(-jit, jit))
    return place(bm, c, eul(*rot))

def iovoid(a, b, rw, rd, sub=1, jit=0.0, seed=1, up=Vector((0, 0, 1))):
    a, b = Vector(a), Vector(b)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    rnd = random.Random(seed)
    L = (b - a).length / 2
    for v in bm.verts:
        v.co = Vector((v.co.x * rw, v.co.y * rd, v.co.z * L)) * (1 + rnd.uniform(-jit, jit))
    return place(bm, (a + b) / 2, frame(a, b, up))

def cone(base, tip, r0, r1=0.004, n=6):
    base, tip = Vector(base), Vector(tip); L = (tip - base).length
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r0, radius2=r1, depth=L)
    bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
    return place(bm, base, frame(base, tip, Vector((0, 1, 0))))

def hexcyl(c, r, thick, axis, n=6, bev=.012):
    """Disque à n pans (oreille) d'axe `axis`."""
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r * .82, depth=thick)
    chamfer(bm, bev, 1)
    ax = Vector(axis).normalized()
    return place(bm, c, frame(Vector((0, 0, 0)), ax, Vector((0, 0, 1))))

# ======================================================================= CORPS
make("body_core", ico((0, .05, 1.12), (.62, .62, .6), sub=1, jit=.03, seed=3), "fur_white")
make("belly", ico((0, .1, .62), (.55, .55, .36), sub=1, jit=.03, seed=4), "fur_ice", parent="body_core")
make("rump", ico((0, .4, 1.0), (.52, .38, .46), sub=1, jit=.03, seed=6), "fur_white", parent="body_core")
make("fluff_1", ico((0, -.12, 1.5), (.5, .45, .33), sub=1, jit=.04, seed=7), "fur_white", parent="body_core")
make("fluff_2", ico((0, .2, 1.45), (.46, .34, .3), sub=1, jit=.04, seed=8), "fur_white", parent="body_core")
make("tail_stub", cone((0, .7, 1.05), (0, .95, 1.15), .17, .06), "fur_white", parent="rump")

# ======================================================================= MASSES EXTRUDÉES DEPUIS LA CAPTURE (silhouette fidèle)
# Plaque d'épaule droite : deux lames qui se chevauchent, la bande cyan est dans le joint
BLADE_U = [(380, 360), (410, 327), (443, 322), (465, 333), (480, 352), (478, 366), (458, 384), (428, 424), (396, 462), (350, 490), (353, 467), (370, 437), (357, 410), (373, 383)]
BLADE_L = [(372, 527), (410, 510), (447, 480), (490, 447), (517, 437), (530, 423), (506, 378), (500, 384), (487, 395), (455, 435), (415, 473), (385, 495)]
pxhull("shoulder_blade_up", BLADE_U, 5.75, .5, shrink=.8, bev=.04, parent="body_core", seed=11)
pxhull("shoulder_blade_low", BLADE_L, 5.65, .55, shrink=.8, bev=.04, parent="body_core", seed=12)
# lobes de fourrure du dos (derrière la tête)
BACK = [(330, 300), (370, 268), (430, 262), (470, 290), (490, 330), (470, 350), (400, 340), (350, 345)]
STRIPE = [(465, 351), (483, 347), (497, 365), (497, 375), (478, 392), (462, 419), (447, 443), (430, 449), (430, 437), (436, 413), (447, 392), (458, 368)]
pxhull("shoulder_stripe", STRIPE, 5.62, .12, shrink=.95, bev=0.0, mat="cyan_glow", parent="body_core", seed=14)
pxhull("fur_back_lobe", BACK, 5.95, .7, shrink=.85, bev=.05, parent="body_core", seed=13)
# côté gauche : épaule cachée derrière la tête
make("shoulder_ball_l", ico((-.55, -.2, 1.15), (.33, .4, .36), sub=1, jit=.03, seed=9), "fur_white", parent="body_core")

# ======================================================================= TÊTE (volume extrudé : crâne, museau, oreilles, bajoues)
SKULL = [(205, 318), (245, 298), (305, 296), (352, 322), (380, 372), (378, 430), (345, 470), (285, 470), (225, 468), (183, 438), (172, 380), (182, 340)]
pxhull("head", SKULL, 5.35, .7, shrink=.78, bev=.07, seg=2, parent="body_core", jit=.01, seed=21)
MUZ = [(197, 397), (240, 382), (285, 393), (293, 447), (263, 467), (203, 453)]
pxhull("muzzle", MUZ, 5.2, .4, shrink=.8, bev=.04, seg=2, mat="bear_navy", parent="head", seed=22)
NOSE = [(197, 410), (247, 407), (223, 428)]
pxhull("nose", NOSE, 5.17, .12, shrink=.8, bev=.012, seg=1, mat="navy_deep", parent="muzzle", seed=23)
for (nm, c, r) in (("l", (202, 303), 27), ("r", (338, 308), 28)):
    o, dr = px_ray(*c); p = o + dr * 5.55
    ear = hexcyl(p, r / 255 * 1.0, .13, -dr)
    make("ear_" + nm, ear, "fur_white", parent="head", zs=1.0)
    o, dr = px_ray(c[0] - (3 if nm == "l" else 0), c[1] + 4); p2 = o + dr * 5.5
    make("ear_in_" + nm, hexcyl(p2, r / 255 * .62, .13, -dr), "bear_navy", parent="ear_" + nm, zs=1.0)
CHEEK_L = [(148, 450), (160, 393), (177, 380), (193, 390), (193, 407), (223, 480), (225, 517), (205, 497)]
pxhull("cheek_l", CHEEK_L, 5.4, .45, shrink=.8, bev=.025, seg=1, parent="head", seed=24)

# ======================================================================= POITRAIL (bleu clair)
CHEST = [(240, 462), (300, 455), (372, 452), (382, 520), (330, 552), (260, 545)]
pxhull("chest", CHEST, 5.9, .5, shrink=.8, bev=.05, mat="fur_ice", parent="body_core", seed=25)

# ======================================================================= PATTES (volumes extrudés depuis la capture, posés sur le sol)
PAWS = {
  "fl": dict(poly=[(152, 607), (175, 555), (203, 548), (218, 552), (253, 577), (287, 598), (287, 657), (247, 663), (220, 630), (180, 602)], g=(247, 663),
             claws=[((160, 606), (138, 667)), ((190, 606), (167, 672)), ((217, 614), (200, 675))], rc=15),
  "fr": dict(poly=[(353, 620), (377, 573), (413, 565), (450, 582), (480, 620), (483, 653), (467, 683), (440, 680), (400, 650), (370, 640)], g=(467, 683),
             claws=[((363, 628), (340, 687)), ((393, 622), (380, 693)), ((430, 636), (420, 695))], rc=17),
  "rl": dict(poly=[(298, 570), (307, 558), (367, 553), (368, 573), (330, 600), (305, 596)], g=(335, 600),
             claws=[((300, 580), (293, 620)), ((325, 578), (317, 623)), ((352, 582), (347, 620))], rc=12),
  "rr": dict(poly=[(490, 550), (533, 547), (552, 583), (550, 627), (510, 630), (492, 582)], g=(530, 630),
             claws=[((493, 597), (494, 622)), ((514, 588), (507, 637))], rc=12),
}
for k, P in PAWS.items():
    dg = gdist(*P["g"])
    pxhull(k + "_paw", P["poly"], dg - .1, .42, shrink=.85, bev=.035, seg=1, mat="bear_navy", parent="body_core", ground=True, seed=hash(k) % 50)
    cl = [pxcone(b, t, dg - .22, dg - .32, P["rc"] / 255 * 1.05) for b, t in P["claws"]]
    make(k + "_claws", merge(*cl), "claw_white", parent=k + "_paw", zs=1.0)
# jambes et flanc bleu clair
pxhull("fl_leg", [(165, 578), (172, 520), (205, 480), (250, 470), (285, 520), (290, 592), (250, 588), (215, 565)], 5.95, .5, shrink=.8, bev=.05, mat="fur_ice", parent="body_core", seed=31)
pxhull("flank_ice", [(372, 560), (380, 495), (450, 455), (510, 445), (540, 480), (546, 552), (500, 556), (487, 600), (470, 598), (440, 590), (395, 585)], 6.05, .6, shrink=.8, bev=.05, mat="fur_ice", parent="body_core", seed=32)

# ======================================================================= DÉCORS (pixels de la capture)
O = [(237, 317), (226, 330), (231, 343), (250, 350), (270, 346), (281, 333), (283, 316)]
I = [(240, 319), (236, 331), (241, 339), (252, 342), (265, 339), (273, 331), (279, 318)]
polydecal("moon", "head", O + I[::-1], "cyan_glow", th=.012)
decal("brow_l", "head", [(185, 364), (213, 368), (214, 388), (188, 392)], "navy_deep", th=.008)
decal("brow_r", "head", [(268, 372), (320, 364), (300, 392), (270, 394)], "navy_deep", th=.008)
decal("eye_l", "head", [(192, 370), (210, 374), (212, 383), (194, 384)], "cyan_glow", th=.016)
decal("eye_r", "head", [(270, 378), (296, 372), (303, 382), (280, 391)], "cyan_glow", th=.016)

# ======================================================================= parentage
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "ours_polaire_lune.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.85, 0.95, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.2
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Window"], sep.inputs[0]); wl.new(sep.outputs["Y"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = .62; ramp.color_ramp.elements[0].color = (.50, .64, .75, 1)
ramp.color_ramp.elements[1].position = 1.0; ramp.color_ramp.elements[1].color = (.10, .40, .70, 1)
wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=80); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 40
chk.inputs["Color1"].default_value = (.13, .145, .21, 1); chk.inputs["Color2"].default_value = (.155, .17, .24, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.2; sun.color = (1.0, .97, .95); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(45), math.radians(0), math.radians(40))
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
