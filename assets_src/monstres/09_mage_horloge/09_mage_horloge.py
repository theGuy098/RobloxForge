# Mage horloge flottant (09) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 09_mage_horloge.py -- <dossier_fiche> <dossier_sortie> [vues]
#   vues : capture (même cadrage que reference.jpg), face, profil, dessus, trois_quarts
# Méthode : la caméra CAP est calée sur la capture ; les points clés sont mesurés en pixels sur
# reference.jpg puis « déprojetés » (rayon caméra -> plan de profondeur choisi), ce qui donne la
# position exacte vue de la caméra ; chaque pièce reçoit ensuite une vraie épaisseur 3D autour.
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree
from mathutils.geometry import intersect_line_plane

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_09_mage_horloge")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

EMIT = 0.85          # la capture affiche des cyans un peu plus sombres que le hex (spec : 2.0)
M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .6
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = EMIT
    if c["id"] in ("cream_face", "blade_cream"):   # la capture est plus chaude/lumineuse que l'éclairage de scène
        b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = .28
    M[c["id"]] = m

# ======================================================================= caméra de la capture (créée d'abord : sert à déprojeter)
RES = (640, 950)
CAP = dict(fov=40, dist=8.1, height=2.9, pitch=6.3, yaw=12.0, shift=(-0.0505, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
scene.render.resolution_x, scene.render.resolution_y = RES
cam_data = bpy.data.cameras.new("cam_capture"); cam_data.sensor_fit = "VERTICAL"; cam_data.angle_y = math.radians(CAP["fov"])
cam_data.shift_x, cam_data.shift_y = CAP["shift"]
CAMO = bpy.data.objects.new("cam_capture", cam_data); scene.collection.objects.link(CAMO)
CAMO.location = CAP["loc"]; CAMO.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
bpy.context.view_layer.update()
_tr, _br, _bl, _tl = [Vector(v) for v in cam_data.view_frame(scene=scene)]
CAMDIR = (CAMO.matrix_world.to_3x3() @ Vector((0, 0, -1))).normalized()

def ray_px(px, py):
    loc = _tl + (_tr - _tl) * (px / RES[0]) + (_bl - _tl) * (py / RES[1])
    return CAP["loc"], (CAMO.matrix_world.to_3x3() @ loc).normalized()

def U(px, py, y=0.0):
    """Point 3D vu au pixel (px, py) de la capture, sur le plan y=const."""
    o, d = ray_px(px, py)
    return Vector(intersect_line_plane(o, o + d, Vector((0, y, 0)), Vector((0, 1, 0))))

def pxm(n, y=0.0, px=368, py=470):
    """Longueur en mètres de n pixels à la profondeur y."""
    return (U(px + n, py, y) - U(px, py, y)).length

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

def rot_about(bm, pivot, R):
    pivot = Vector(pivot)
    mat = Matrix.Translation(pivot) @ R.to_4x4() @ Matrix.Translation(-pivot)
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts)
    return bm

def block(size, loc=(0, 0, 0), R=None, bev=.03, seg=2, taper=(1, 1), shear=(0, 0), bottom=(1, 1)):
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

def slab(px_poly, yf, yb, bev=0.0, seg=1, back_scale=1.0, back_dz=0.0):
    """Volume prismatique : contour (pixels) déprojeté sur le plan avant yf et le plan arrière yb (convexe)."""
    F = [U(px, py, yf) for px, py in px_poly]
    c = sum(F, Vector()) / len(F)
    B = []
    for px, py in px_poly:
        p = U(px, py, yb); cb = c.copy(); cb.y = yb
        B.append(cb + (p - cb) * back_scale + Vector((0, 0, back_dz)))
    return hull(F + B, bev, seg)

def sphere(r, loc, seg=12, rings=8):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    return place(bm, loc)

def annulus_y(r_in, r_out, y0, y1, x, z, n=24, bev=.0, seg=2, phase=0.0):
    bm = bmesh.new(); rings = []
    for (r, y) in ((r_out, y0), (r_in, y0), (r_in, y1), (r_out, y1)):
        rings.append([bm.verts.new((x + r * math.cos(2 * math.pi * i / n + phase), y, z + r * math.sin(2 * math.pi * i / n + phase))) for i in range(n)])
    for k in range(4):
        A, B = rings[k], rings[(k + 1) % 4]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    chamfer(bm, bev, seg)
    return bm

def cyl_y(r1, r2, y0, y1, x, z, n=24, bev=0.0, seg=2):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=abs(y1 - y0))
    R = Matrix(((1, 0, 0), (0, 0, 1), (0, 1, 0))) if y1 > y0 else Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    bmesh.ops.transform(bm, matrix=R.to_4x4(), verts=bm.verts)
    chamfer(bm, bev, seg)
    return place(bm, (x, (y0 + y1) / 2, z))

def ring_on(center, axis, r_in, r_out, thick, n=20, bev=.008, phase=0.0):
    bm = annulus_y(r_in, r_out, -thick / 2, thick / 2, 0, 0, n=n, bev=bev, seg=1, phase=phase)
    ax = Vector(axis).normalized(); ref = Vector((0, 0, 1)) if abs(ax.z) < .9 else Vector((1, 0, 0))
    x = ref.cross(ax).normalized(); z = x.cross(ax)
    R = Matrix((x, ax, z)).transposed()
    return place(bm, center, R)

def disc_on(center, axis, r, thick, n=20, bev=.006):
    bm = cyl_y(r, r, -thick / 2, thick / 2, 0, 0, n=n, bev=bev, seg=1)
    ax = Vector(axis).normalized(); ref = Vector((0, 0, 1)) if abs(ax.z) < .9 else Vector((1, 0, 0))
    x = ref.cross(ax).normalized(); z = x.cross(ax)
    return place(bm, center, Matrix((x, ax, z)).transposed())

def tube(path, w, d, closed=False, depth_axis=Vector((0, 1, 0)), bev=0.0, axes=None):
    """Tube à section rectangulaire (w dans le plan, d selon depth_axis ou axes[i]) le long d'une polyligne."""
    bm = bmesh.new(); rings = []
    n = len(path)
    for i, p in enumerate(path):
        if axes is not None: depth_axis = axes[i]
        a = path[max(i - 1, 0)] if not closed else path[(i - 1) % n]
        b = path[min(i + 1, n - 1)] if not closed else path[(i + 1) % n]
        t = (Vector(b) - Vector(a)).normalized()
        r = t.cross(depth_axis).normalized(); dd = r.cross(t).normalized()
        rings.append([bm.verts.new(Vector(p) + r * sx * w / 2 + dd * sy * d / 2) for sx, sy in ((1, 1), (-1, 1), (-1, -1), (1, -1))])
    m = n if closed else n - 1
    for i in range(m):
        A, B = rings[i], rings[(i + 1) % n]
        for k in range(4):
            bm.faces.new((A[k], A[(k + 1) % 4], B[(k + 1) % 4], B[k]))
    if not closed:
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    chamfer(bm, bev, 1)
    return bm

def loft(rings, n=24, p=1.0, cap_top=True, cap_bot=True, zfn=None):
    """Volume par sections elliptiques : rings = [(z, rx, ry, xc, yc)], a=0 devant (-Y). zfn(a, i) décale z."""
    bm = bmesh.new(); R = []
    for i, (z, rx, ry, xc, yc) in enumerate(rings):
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n
            s, c = math.sin(a), math.cos(a)
            sx = math.copysign(abs(s) ** p, s); cy = math.copysign(abs(c) ** p, c)
            zz = z + (zfn(a, i) if zfn else 0)
            ring.append(bm.verts.new((xc + rx * sx, yc - ry * cy, zz)))
        R.append(ring)
    for i in range(len(R) - 1):
        for k in range(n):
            k2 = (k + 1) % n
            bm.faces.new((R[i][k], R[i][k2], R[i + 1][k2], R[i + 1][k]))
    if cap_top: bm.faces.new(R[0])
    if cap_bot: bm.faces.new(R[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)

def make(name, bm, mats, split=False, parent=None, smooth=True, mat_fn=None):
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

def vein_px(name, target, pts, mat, w=.024, th=.018, parent=None, sub=4):
    """Bande/filet : points en pixels de la capture, projetés sur `target` depuis la caméra."""
    tree = BVH[target]; hits = []
    dense = []
    for a_, b_ in zip(pts, pts[1:]):
        for t_ in range(sub): dense.append((a_[0] + (b_[0] - a_[0]) * t_ / sub, a_[1] + (b_[1] - a_[1]) * t_ / sub))
    dense.append(pts[-1])
    for (px, py) in dense:
        o, d = ray_px(px, py)
        loc, nor, _, _ = tree.ray_cast(o, d)
        if loc is None: print("veine hors cible", name, (px, py)); continue
        hits.append((loc + nor * (th * .5 + .002), nor))
    parts = []
    for k, ((a, na), (b, nb)) in enumerate(zip(hits, hits[1:])):
        n = (na + nb).normalized(); t = (b - a); L = t.length
        if L < 1e-4: continue
        t.normalize(); s = n.cross(t).normalized(); n = t.cross(s)
        R = Matrix((s, n, t)).transposed()
        bm = block((w, th, L + w * .5), bev=0)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, R))
    if parts: make(name, merge(*parts), mat, parent=parent or target, smooth=False)

def cast_px(px, py, targets):
    o, d = ray_px(px, py); best = None
    for t in targets:
        loc, nor, _, dist = BVH[t].ray_cast(o, d)
        if loc is not None and (best is None or dist < best[2]): best = (loc, nor, dist)
    return best

def band_px(name, targets, pts, mat, w=.06, th=.035, parent=None, sub=6, closed=False, smooth=True, bev=.008):
    """Liseré continu (tube rectangulaire) : polyligne en pixels projetée sur les cibles, posé selon la normale."""
    if isinstance(targets, str): targets = [targets]
    dense = []
    seq = pts + ([pts[0]] if closed else [])
    for a_, b_ in zip(seq, seq[1:]):
        for t_ in range(sub): dense.append((a_[0] + (b_[0] - a_[0]) * t_ / sub, a_[1] + (b_[1] - a_[1]) * t_ / sub))
    if not closed: dense.append(pts[-1])
    path, axes = [], []
    for (px, py) in dense:
        h = cast_px(px, py, targets)
        if h is None: print("liseré hors cible", name, (px, py)); continue
        path.append(h[0] + h[1] * (th * .5 - .004)); axes.append(h[1])
    # lisse les normales (évite les à-coups)
    sm = [(axes[max(i - 1, 0)] + axes[i] * 2 + axes[min(i + 1, len(axes) - 1)]).normalized() for i in range(len(axes))]
    make(name, tube(path, w, th, closed=closed, axes=sm, bev=bev), mat, parent=parent or targets[0], smooth=smooth)

def decal_px(name, target, poly, mat, parent=None, th=.012, smooth=False):
    """Décor plat : polygone en pixels projeté depuis la caméra sur `target`, épaissi selon la normale."""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (px, py) in poly:
        o, d = ray_px(px, py)
        loc, nor, _, _ = tree.ray_cast(o, d)
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .002 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=smooth)

def mirror_name(base, px): return base + (".R" if px < 368 else ".L")   # -X = droite du monstre

# ======================================================================= ROBE : cloche lofted, ourlet, couche basse à pointes
def robe_ring(row, pl, pr, ry, yc=0.0, p=1.0):
    a, b = U(pl, row, yc), U(pr, row, yc)
    return ((a.z + b.z) / 2, (b.x - a.x) / 2, ry, (a.x + b.x) / 2, yc)

HEM_ROW = 626
robe_rings = [robe_ring(452, 335, 401, .20), robe_ring(500, 318, 418, .27), robe_ring(540, 303, 437, .31, -.02),
              robe_ring(575, 296, 452, .37, -.03), robe_ring(598, 281, 474, .45, -.05), robe_ring(614, 256, 498, .52, -.06),
              robe_ring(HEM_ROW, 249, 505, .55, -.06)]
HEM_Z = robe_rings[-1][0]
robe_rings[0] = (robe_rings[0][0], .2, .18, 0, 0)
robe_rings.append((HEM_Z + .05, robe_rings[-1][1] * .9, robe_rings[-1][2] * .9, robe_rings[-1][3], -.06))

def robe_mat(p, c):
    return 1 if (abs(p.normal.x) > .62 and c.z < 1.6) else 0
make("robe_core", loft(robe_rings, n=32, p=.9), ("fur_dark", "fur_mid"), mat_fn=robe_mat)

def low_drop(a, i):
    if i != 2: return 0
    d = abs(math.degrees(math.atan2(math.sin(a), math.cos(a))))
    return -(.16 * max(0, 1 - abs(d - 50) / 20) + .10 * max(0, 1 - abs(d - 95) / 25) + .06 * max(0, 1 - abs(d - 150) / 30))
r_last = robe_rings[-2]
low = loft([(HEM_Z + .12, r_last[1] * .88, r_last[2] * .88, r_last[3], -.05),
            (HEM_Z - .02, r_last[1] * .96, r_last[2] * .96, r_last[3], -.06),
            (HEM_Z - .07, r_last[1] * .94, r_last[2] * .94, r_last[3], -.06)], n=48, p=.9, zfn=low_drop)
make("robe_fold_low", low, "fur_dark", parent="robe_core")

# tablier avant (pointe de robe) : plaque épaisse posée sur la robe, pointe sous l'ourlet
def apron():
    rows = [(456, 351, 385), (520, 341, 391), (580, 327, 398), (620, 313, 402), (645, 313, 400), (676, 331, 371), (707, 349.5, 350.5)]
    tree = BVH["robe_core"]; F, B = [], []
    last_y = None
    for (row, l, r) in rows:
        fr, br = [], []
        for k in range(5):
            px = l + (r - l) * k / 4
            o, d = ray_px(px, row)
            loc, nor, _, _ = tree.ray_cast(o, d)
            if loc is None:
                yy = last_y[k] if last_y else -.5
                loc = U(px, row, yy); nor = Vector((0, -1, -.2)).normalized()
            bulge = .012 * math.sin(math.pi * k / 4)
            fr.append(loc + nor * (.03 + bulge)); br.append(loc - nor * .02)
        last_y = [p.y for p in br]
        F.append(fr); B.append(br)
    bm = bmesh.new()
    FV = [[bm.verts.new(p) for p in row] for row in F]
    BV = [[bm.verts.new(p) for p in row] for row in B]
    for i in range(len(FV) - 1):
        for k in range(4):
            bm.faces.new((FV[i][k], FV[i][k + 1], FV[i + 1][k + 1], FV[i + 1][k]))
            bm.faces.new((BV[i][k + 1], BV[i][k], BV[i + 1][k], BV[i + 1][k + 1]))
        bm.faces.new((FV[i][0], FV[i + 1][0], BV[i + 1][0], BV[i][0]))
        bm.faces.new((FV[i][4], BV[i][4], BV[i + 1][4], FV[i + 1][4]))
    bm.faces.new([FV[0][k] for k in range(5)] + [BV[0][k] for k in range(4, -1, -1)])
    bm.faces.new([FV[-1][k] for k in range(4, -1, -1)] + [BV[-1][k] for k in range(5)])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm
make("robe_tip", apron(), "fur_dark", parent="robe_core")
band_px("robe_line", "robe_tip", [(367, 462), (364, 520), (360, 580), (355, 636)], "glow_cyan", w=pxm(6, -.4), th=.02, bev=.004)
decal_px("robe_tip_gem_rim", "robe_tip", [(352, 632), (365, 653), (352, 675), (339, 653)], "gold", th=.022)
decal_px("robe_tip_gem", "robe_tip", [(352, 638), (360, 653), (352, 668), (344, 653)], "gem_cyan", parent="robe_tip_gem_rim", th=.036)
# liserés dorés en L : bord du tablier puis ourlet vers l'extérieur
band_px("robe_trim.R", ["robe_tip", "robe_core"], [(353, 468), (344, 520), (331, 575), (321, 616), (300, 630), (262, 643)], "gold", w=pxm(13, -.4), th=.05)
band_px("robe_trim.L", ["robe_tip", "robe_core"], [(382, 468), (389, 520), (395, 575), (399, 614), (428, 634), (463, 655)], "gold", w=pxm(13, -.4), th=.05)

# ======================================================================= BUSTE : plastron derrière les cadrans, revers dorés
make("torso", sphere((.44, .30, .40), (0, .02, U(368, 420, 0).z), seg=16, rings=10), "fur_dark", parent="robe_core")
for poly, tr, nm in (([(345, 490), (302, 505), (292, 518), (296, 542), (345, 546)], [(338, 499), (298, 514), (298, 538)], "robe_fold.R"),
                     ([(391, 490), (446, 505), (458, 518), (456, 545), (391, 546)], [(395, 499), (452, 515), (456, 541)], "robe_fold.L")):
    make(nm, slab(poly, -.27, .05, bev=.012, back_scale=.85), "fur_dark", parent="torso")
    band_px("collar_gold" + nm[-2:], nm, tr, "gold", w=pxm(10, -.3), th=.045)

# ======================================================================= TÊTE : sphère sombre, œil-losange cyan, sourcil doré
HEAD_Y = -.33
hc = U(366, 414, HEAD_Y); hr = pxm(45, HEAD_Y)
make("head", sphere((hr, hr * .95, hr * 1.0), hc, seg=20, rings=12), "fur_dark", parent="torso")
EYE = [(335, 413), (363, 390), (393, 413), (363, 436)]
band_px("eye_outline", "head", EYE, "glow_cyan", w=pxm(6, HEAD_Y), th=.022, closed=True, smooth=False, sub=5, bev=.003)
band_px("eye_glow", "head", [(344, 413), (363, 397), (384, 413), (363, 429)], "gem_cyan", parent="eye_outline", w=pxm(2.5, HEAD_Y), th=.012, closed=True, smooth=False, sub=5, bev=0)
decal_px("eye_pupil", "head", [(358, 396), (365, 413), (358, 430), (351, 413)], "fur_dark", parent="eye_outline", th=.03, smooth=True)
band_px("eye_arrow", "head", [(388, 403), (399, 413), (388, 423)], "glow_cyan", parent="eye_outline", w=pxm(4, HEAD_Y), th=.018, sub=3, bev=0)
band_px("eye_brow", "head", [(331, 404), (347, 390), (364, 378), (384, 392), (403, 406)], "gold", w=pxm(3.5, HEAD_Y), th=.014, sub=4, bev=0)

# capuche : cou, deux oreilles pointues, pointe dorée centrale
NECK_Y = -.10
make("neck", segment(U(368, 378, NECK_Y), U(368, 338, NECK_Y), pxm(22, NECK_Y), .16, bev=.02), "fur_dark", parent="head")
hoodL = slab([(366, 348), (350, 344), (339, 325), (341, 302), (355, 313), (367, 318)], NECK_Y - .1, NECK_Y + .12, bev=.012, back_scale=.85)
hoodR = slab([(370, 348), (386, 344), (401, 325), (397, 301), (383, 313), (369, 318)], NECK_Y - .1, NECK_Y + .12, bev=.012, back_scale=.85)
make("hood_tip", merge(hoodL, hoodR), "fur_dark", parent="neck")
spk = merge(hull([U(368, 296, NECK_Y - .13), U(378, 318, NECK_Y - .13), U(368, 346, NECK_Y - .13), U(358, 318, NECK_Y - .13),
                  U(368, 318, NECK_Y - .21), U(368, 318, NECK_Y - .05)]))
make("hood_spike", spk, "gold", parent="hood_tip")

# ======================================================================= HALO : arc doré en fer à cheval, arc cyan, pointes en étoile
HALO_Y = .30
HC = (382, 338)
def arc_px(r, a0, a1, n, y):
    pts = [U(HC[0] + r * math.cos(math.radians(a0 + (a1 - a0) * k / n)), HC[1] - r * math.sin(math.radians(a0 + (a1 - a0) * k / n)), y) for k in range(n + 1)]
    return pts
gpath = [U(HC[0] + 74, HC[1] + 8, HALO_Y)] + arc_px(74, 0, 180, 20, HALO_Y) + [U(HC[0] - 74, HC[1] + 8, HALO_Y)]
make("halo_outer", tube(gpath, pxm(13, HALO_Y), .09, bev=.012), "gold", parent="torso")
make("halo_inner", tube(arc_px(58, -2, 182, 20, HALO_Y - .04), pxm(7, HALO_Y), .04), "glow_cyan", parent="halo_outer")

def star(tip, inner, half_w, y, depth=.07, cross=.45):
    """Pointe en étoile : losange long (tip -> inner) et losange court en travers, épaisseur `depth`."""
    t, i = Vector(tip), Vector(inner)
    u = (t - i); L = u.length; u.normalize(); pr = Vector((-u.y, u.x))
    m = i + u * L * .42
    P = lambda q: (q.x, q.y)
    pts = [P(t), P(m + pr * half_w), P(i), P(m - pr * half_w)]
    A = [U(px, py, y) for px, py in pts]
    c = U(m.x, m.y, y)
    bms = [hull(A + [c + Vector((0, -depth, 0)), c + Vector((0, depth * .6, 0))])]
    q = [P(m + pr * half_w * 2.2), P(m + u * half_w * .8), P(m - pr * half_w * 2.2), P(m - u * half_w * .8)]
    B = [U(px, py, y) for px, py in q]
    bms.append(hull(B + [c + Vector((0, -depth * .7, 0)), c + Vector((0, depth * .5, 0))]))
    return merge(*bms)
make("halo_spike_top", star((377, 239), (377, 292), 10, HALO_Y - .03), "gold", parent="halo_outer")
make("halo_spike_side.R", star((279, 287), (329, 311), 8, HALO_Y - .02), "gold", parent="halo_outer")
make("halo_spike_side.L", star((480, 289), (431, 312), 8, HALO_Y - .02), "gold", parent="halo_outer")

# ======================================================================= CADRANS en croissant autour de la tête
CLOCK_Y = -.26          # face avant de la partie crème
def circ_pts(c, r, a_center, span, n):
    return [(c[0] + r * math.cos(math.radians(a_center - span / 2 + span * k / n)),
             c[1] - r * math.sin(math.radians(a_center - span / 2 + span * k / n))) for k in range(n + 1)]

def crescent_2d(C1, r1, C2, r2, n=28):
    """Croissant = disque (C1,r1) moins disque (C2,r2). Renvoie arc extérieur et arc intérieur (pixels), haut -> bas."""
    dx, dy = C2[0] - C1[0], C2[1] - C1[1]; dd = math.hypot(dx, dy)
    a = (r1 * r1 - r2 * r2 + dd * dd) / (2 * dd); h = math.sqrt(max(r1 * r1 - a * a, 0))
    mx, my = C1[0] + a * dx / dd, C1[1] + a * dy / dd
    P1 = (mx - h * dy / dd, my + h * dx / dd); P2 = (mx + h * dy / dd, my - h * dx / dd)
    ang = lambda c, p: math.atan2(-(p[1] - c[1]), p[0] - c[0])
    # extérieur : de P_haut à P_bas en passant par le côté opposé à C2
    top, bot = (P1, P2) if P1[1] < P2[1] else (P2, P1)
    a_t, a_b = ang(C1, top), ang(C1, bot)
    away = math.atan2(-(C1[1] - C2[1]), C1[0] - C2[0])
    def sweep(c, r, a0, a1, via):
        # choisit le sens qui passe par `via`
        d = (a1 - a0) % (2 * math.pi)
        m = (via - a0) % (2 * math.pi)
        if m > d: d = d - 2 * math.pi
        return [(c[0] + r * math.cos(a0 + d * k / n), c[1] - r * math.sin(a0 + d * k / n)) for k in range(n + 1)]
    outer = sweep(C1, r1, a_t, a_b, away)
    toward = math.atan2(-(C1[1] - C2[1]), C1[0] - C2[0])
    inner = sweep(C2, r2, ang(C2, top), ang(C2, bot), toward)
    return outer, inner

def strip_solid(O, I, yf_o, yf_i, depth, shared_ends=True):
    """Solide entre deux polylignes (avant), extrudé de `depth` vers +Y. O, I : listes de Vector (même longueur)."""
    bm = bmesh.new(); n = len(O)
    def V(p): return bm.verts.new(p)
    Of = [V(p) for p in O]; Ob = [V(p + Vector((0, depth, 0))) for p in O]
    If = [V(p) for p in I]; Ib = [V(p + Vector((0, depth, 0))) for p in I]
    for i in range(n - 1):
        bm.faces.new((Of[i], Of[i + 1], If[i + 1], If[i]))
        bm.faces.new((Ob[i], Ib[i], Ib[i + 1], Ob[i + 1]))
        bm.faces.new((Of[i], Ob[i], Ob[i + 1], Of[i + 1]))
        bm.faces.new((If[i], If[i + 1], Ib[i + 1], Ib[i]))
    bm.faces.new((Of[0], If[0], Ib[0], Ob[0])); bm.faces.new((Of[-1], Ob[-1], Ib[-1], If[-1]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def clock(side, C1, r1, C2, r2, tilt):
    nm = ".R" if side < 0 else ".L"
    outer, inner = crescent_2d(C1, r1, C2, r2)
    O = [U(px, py, CLOCK_Y) for px, py in outer]; I = [U(px, py, CLOCK_Y) for px, py in inner]
    # pivot : milieu des pointes ; les bords extérieurs partent vers l'arrière (épaisseur 3D plausible)
    piv = (O[0] + O[-1]) / 2
    Rt = eul(0, 0, -side * tilt)
    face = strip_solid(O, I, CLOCK_Y, CLOCK_Y, .13)
    # bordure dorée : bande sur l'arc extérieur, devant et derrière la face crème
    rim_w = 10
    Ro, Ri = [], []
    for (px, py) in outer:
        vx, vy = px - C1[0], py - C1[1]; L = math.hypot(vx, vy)
        q = (C1[0] + vx / L * (r1 - rim_w), C1[1] + vy / L * (r1 - rim_w))
        if math.hypot(q[0] - C2[0], q[1] - C2[1]) < r2:   # près des pointes : rabattre sur le bord intérieur
            lo, hi = r1 - rim_w, r1
            for _ in range(30):
                mid = (lo + hi) / 2; qq = (C1[0] + vx / L * mid, C1[1] + vy / L * mid)
                if math.hypot(qq[0] - C2[0], qq[1] - C2[1]) < r2: lo = mid
                else: hi = mid
            q = (C1[0] + vx / L * hi, C1[1] + vy / L * hi)
        Ro.append(U(px, py, CLOCK_Y - .035) + Vector((0, 0, 0))); Ri.append(U(q[0], q[1], CLOCK_Y - .035))
    # élargit légèrement la bordure vers l'extérieur (le croissant crème est dessous)
    rim = strip_solid([o + (o - i).normalized() * .006 if (o - i).length > 1e-4 else o for o, i in zip(Ro, Ri)], Ri, 0, 0, .2)
    # repères des heures (or) et des minutes (fins, sombres)
    ticks, minis = [], []
    for k in range(60):
        a = math.radians(k * 6)
        big = k % 5 == 0
        r_a, r_b = (r1 - rim_w - 4, r1 - rim_w - 20) if big else (r1 - rim_w - 2, r1 - rim_w - 7)
        pa = (C1[0] + r_a * math.cos(a), C1[1] - r_a * math.sin(a)); pb = (C1[0] + r_b * math.cos(a), C1[1] - r_b * math.sin(a))
        if min(math.hypot(p[0] - C2[0], p[1] - C2[1]) for p in (pa, pb)) < r2 + 3: continue
        A, B = U(*pa, CLOCK_Y - .006), U(*pb, CLOCK_Y - .006)
        if big: ticks.append(segment(A, B, pxm(6, CLOCK_Y), .02, bev=.004, seg=1, up=Vector((0, -1, 0))))
        else: minis.append(segment(A, B, pxm(1.3, CLOCK_Y), .01, bev=0, up=Vector((0, -1, 0))))
    out = {}
    for key, bmx in (("clock_face", face), ("clock_rim", rim), ("clock_tick", merge(*ticks)), ("clock_minute", merge(*minis))):
        rot_about(bmx, piv, Rt); out[key] = bmx
    make("clock_rim" + nm, out["clock_rim"], "gold", parent="torso")
    make("clock_face" + nm, out["clock_face"], "cream_face", parent="clock_rim" + nm)
    make("clock_tick" + nm, out["clock_tick"], "gold", parent="clock_face" + nm, smooth=False)
    make("clock_minute" + nm, out["clock_minute"], "fur_dark", parent="clock_face" + nm, smooth=False)

clock(-1, (348, 412), 90, (483, 412), 160, 14)
clock(+1, (388, 412), 90, (253, 412), 160, 14)

# ======================================================================= ÉPAULIÈRES en gradins
make("shoulder_pad.R", slab([(205, 392), (258, 370), (274, 392), (272, 446), (214, 430)], -.18, .24, bev=.025, back_scale=.92, back_dz=.10), "fur_dark", parent="torso")
make("pad_upper.R", slab([(231, 362), (270, 351), (284, 366), (278, 384), (236, 390)], -.12, .20, bev=.02, back_scale=.9, back_dz=.08), "fur_mid", parent="shoulder_pad.R")
make("shoulder_pad.L", slab([(463, 414), (526, 398), (546, 414), (532, 441), (465, 452)], -.18, .24, bev=.025, back_scale=.92, back_dz=.10), "fur_dark", parent="torso")
make("pad_upper.L", slab([(474, 368), (505, 362), (520, 373), (512, 397), (483, 402)], -.12, .20, bev=.02, back_scale=.9, back_dz=.08), "fur_mid", parent="shoulder_pad.L")
band_px("pad_trim.L", "pad_upper.L", [(485, 398), (500, 390), (517, 377)], "gold", w=pxm(6, 0), th=.035, sub=3)

# ======================================================================= BRAS DROIT (côté -X) : bracelet octogonal face caméra, lame
TO_CAM = (CAP["loc"] - Vector((0, 0, 2))).normalized(); TO_CAM.z = 0; TO_CAM.normalize()
RING_Y = -.36
rc = U(228, 468, RING_Y)
make("arm_upper.R", segment(U(252, 424, .02), rc + Vector((0, .06, 0)), pxm(26, 0), .2, bev=.03), "fur_dark", parent="shoulder_pad.R")
make("arm_band.R", ring_on(rc, -TO_CAM, pxm(25, RING_Y), pxm(39, RING_Y), .11, n=8, bev=.012, phase=math.pi / 8), "gold", parent="arm_upper.R")
make("hand_disc.R", disc_on(rc, -TO_CAM, pxm(26, RING_Y), .07, n=16), "fur_dark", parent="arm_band.R")
g = pxm(16, RING_Y); gf = rc + TO_CAM * .085; rc = rc + TO_CAM * .03
sx_ = Vector((-TO_CAM.y, TO_CAM.x, 0)).normalized()
make("hand_gem.R", hull([rc + Vector((0, 0, g)), rc + Vector((0, 0, -g)), rc + sx_ * g, rc - sx_ * g, gf]), "gem_cyan", parent="arm_band.R")

def kunai(outline, H, rh, base, tip, y, t_max=.06, t_min=.007, sub=4):
    """Lame percée : contour (pixels, ordre de parcours) autour du trou H (rayon rh px), arête centrale base->tip."""
    pts = []
    for a_, b_ in zip(outline, outline[1:] + outline[:1]):
        for k in range(sub): pts.append((a_[0] + (b_[0] - a_[0]) * k / sub, a_[1] + (b_[1] - a_[1]) * k / sub))
    n = len(pts); K = 4
    bx, by = base; tx, ty = tip; ux, uy = tx - bx, ty - by; Lu = math.hypot(ux, uy); ux, uy = ux / Lu, uy / Lu
    def dist_axis(p): return abs((p[0] - bx) * uy - (p[1] - by) * ux)
    dmax = max(dist_axis(p) for p in pts)
    rings2d = []
    for k in range(K + 1):
        ring = []
        for (px, py) in pts:
            a = math.atan2(py - H[1], px - H[0]); hp = (H[0] + rh * math.cos(a), H[1] + rh * math.sin(a))
            f = k / K
            ring.append((hp[0] + (px - hp[0]) * f, hp[1] + (py - hp[1]) * f))
        rings2d.append(ring)
    bm = bmesh.new(); Fv, Bv = [], []
    for k, ring in enumerate(rings2d):
        fr, br = [], []
        for p in ring:
            th = t_min + (t_max - t_min) * max(0, 1 - dist_axis(p) / dmax) ** 1.3
            if k == K: th = t_min
            c = U(p[0], p[1], y)
            fr.append(bm.verts.new(c + Vector((0, -th, 0)))); br.append(bm.verts.new(c + Vector((0, th, 0))))
        Fv.append(fr); Bv.append(br)
    for k in range(K):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((Fv[k][i], Fv[k][j], Fv[k + 1][j], Fv[k + 1][i]))
            bm.faces.new((Bv[k][j], Bv[k][i], Bv[k + 1][i], Bv[k + 1][j]))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((Fv[0][j], Fv[0][i], Bv[0][i], Bv[0][j]))
        bm.faces.new((Fv[K][i], Fv[K][j], Bv[K][j], Bv[K][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

blade_R = kunai([(226, 490), (182, 505), (148, 500), (128, 548), (88, 610), (155, 575), (205, 561), (195, 528), (219, 507)],
                (168, 540), 9, (222, 498), (88, 610), RING_Y + .03)
make("blade.R", blade_R, "blade_cream", parent="arm_band.R")

# ======================================================================= BRAS GAUCHE (côté +X) : avant-bras incliné, bagues dorées, lame
ARM_Y = -.12
a0 = U(478, 428, .0); a1 = U(512, 492, ARM_Y)
make("arm_upper.L", segment(a0, a1, pxm(30, 0), .22, bev=.03), "fur_dark", parent="shoulder_pad.L")
ax = Vector((.33, -.40, -.85)).normalized()
b1 = U(505, 478, ARM_Y - .02); g1 = U(512, 492, ARM_Y - .02); b2 = U(520, 503, ARM_Y - .02)
make("arm_band.L", ring_on(b1, ax, pxm(14, ARM_Y), pxm(34, ARM_Y), .075, n=16, bev=.012), "gold", parent="arm_upper.L")
make("wrist_glow.L", segment(b1 + ax * .02, b2 - ax * .01, pxm(22, ARM_Y), pxm(22, ARM_Y), bev=.03, seg=2), "glow_cyan", parent="arm_band.L")
make("arm_band2.L", ring_on(b2, ax, pxm(10, ARM_Y), pxm(25, ARM_Y), .06, n=16, bev=.01), "gold", parent="wrist_glow.L")
blade_L = kunai([(531, 500), (578, 527), (623, 522), (622, 556), (662, 613), (598, 582), (567, 575), (548, 530), (527, 514)],
                (592, 557), 10, (530, 507), (662, 613), ARM_Y + .02)
make("blade.L", blade_L, "blade_cream", parent="arm_band2.L")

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "mage_horloge.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)], "lo", [round(x, 2) for x in lo], "hi", [round(x, 2) for x in hi])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W"); scene.world = world
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.82, 0.84, 0.92, 1)
wn["Background"].inputs[1].default_value = 1.0
# ciel en dégradé vu par la caméra seulement
sky = wn.new("ShaderNodeBackground"); tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ")
ramp = wn.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].position = .55; ramp.color_ramp.elements[0].color = hex_rgba("#AECAE0")
ramp.color_ramp.elements[1].position = 1.0; ramp.color_ramp.elements[1].color = hex_rgba("#73B4D8")
wl.new(tc.outputs["Window"], sep.inputs[0]); wl.new(sep.outputs["Y"], ramp.inputs[0]); wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=2000); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 24 * 2000 / 60
chk.inputs["Color1"].default_value = (.115, .14, .20, 1); chk.inputs["Color2"].default_value = (.13, .155, .215, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.1; sun.color = (1.0, .96, .9); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun)
so.rotation_euler = Vector((.22, -.30, 1.0)).normalized().to_track_quat("Z", "Y").to_euler()   # vient de devant-droite, haut
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

def shoot(name, cam_ob, res, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = transparent
    ground.is_shadow_catcher = transparent
    scene.camera = cam_ob; scene.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)

if "capture" in only:
    shoot("capture_alpha", CAMO, RES, transparent=True)
    shoot("capture", CAMO, RES)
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
