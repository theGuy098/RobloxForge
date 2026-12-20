# Smilodon rose (16) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 16_smilodon_rose.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_16_smilodon_rose")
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
    if c["id"] == "fur_dark":   # éclairé comme sur la capture (le violet nuit du spec est plus clair à l'écran)
        col = hex_rgba("#37314F"); b.inputs["Base Color"].default_value = col
        b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = .22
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
CAP = dict(res=(640, 950), fov=40, dist=6.4, height=1.5, pitch=4.3, yaw=16.0, shift=(0, 0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
_f = (CAP["res"][1] / 2) / math.tan(math.radians(CAP["fov"]) / 2)
_yw, _pt = math.radians(CAP["yaw"]), math.radians(CAP["pitch"])
FWD = Vector((-math.sin(_yw) * math.cos(_pt), math.cos(_yw) * math.cos(_pt), -math.sin(_pt)))
RIGHT = Vector((math.cos(_yw), math.sin(_yw), 0))
UPV = RIGHT.cross(FWD)

def ray_px(px, py):
    return (FWD + RIGHT * ((px - CAP["res"][0] / 2) / _f) - UPV * ((py - CAP["res"][1] / 2) / _f)).normalized()

def P(px, py, Y):
    """Point monde du pixel (px,py) de la capture sur le plan y=Y."""
    d = ray_px(px, py); t = (Y - CAP["loc"].y) / d.y
    return CAP["loc"] + d * t

def mpp(Y):
    """mètres par pixel au plan y=Y"""
    return (Y - CAP["loc"].y) / _f

def vein_px(name, target, pxs, mat, w=.02, parent=None):
    pass

def decal_px(name, target, pxs, mat, parent=None, th=.012, off=.0):
    tree = BVH[target]; pts = []; nsum = Vector()
    for (px, py) in pxs:
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], ray_px(px, py))
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); nsum += nor
    if len(pts) < 3: return
    n = nsum.normalized()
    make(name, hull([p + n * (.003 + off) for p in pts] + [p + n * (th + off) for p in pts]), mat, parent=parent or target, smooth=False)

def loft(pts, radii, n=8, flat=1.0):
    """Tube lisse suivant `pts`, rayons (rx, ry) par point (rx dans le plan de courbure)."""
    pts = [Vector(p) for p in pts]; bm = bmesh.new(); rings = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        ref = Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((1, 0, 0))
        s = ref.cross(t).normalized(); u = t.cross(s).normalized()
        rx, ry = radii[i]
        rings.append([bm.verts.new(p + s * rx * math.cos(2 * math.pi * k / n) + u * ry * math.sin(2 * math.pi * k / n)) for k in range(n)])
    for i in range(len(pts) - 1):
        for k in range(n):
            k2 = (k + 1) % n
            bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    for ring in (rings[0], rings[-1]):
        if (ring is rings[0]) or True:
            try: bm.faces.new(ring)
            except ValueError: pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def smooth(pts, rad, sub=4):
    pts = [Vector(p) for p in pts]; P_ = [pts[0]] + pts + [pts[-1]]; out = []; ro = []
    for i in range(1, len(P_) - 2):
        p0, p1, p2, p3 = P_[i - 1], P_[i], P_[i + 1], P_[i + 2]
        for k in range(sub):
            t = k / sub; t2, t3 = t * t, t * t * t
            out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
            ro.append(tuple(rad[i - 1][j] * (1 - t) + rad[i][j] * t for j in range(2)))
    out.append(pts[-1]); ro.append(rad[-1])
    return out, ro

def shard(base, tip, w, th, up=Vector((0, 0, 1))):
    """Pointe de crinière : éclat plat (hull) de la base vers la pointe."""
    base, tip = Vector(base), Vector(tip); d = (tip - base).normalized()
    s = d.cross(up).normalized() * w / 2; u = s.cross(d).normalized() * th / 2
    pts = [base + s + u, base + s - u, base - s + u, base - s - u, tip, (base + tip) / 2 + s * .75 + u * .5, (base + tip) / 2 - s * .75 - u * .5]
    return hull(pts)

def claw(base, direction, r=.045, L=.13):
    d = Vector(direction).normalized(); s = d.cross(Vector((0, 0, 1))).normalized(); u = s.cross(d).normalized()
    pts = [base + s * r + u * r * .8, base + s * r - u * r * .8, base - s * r + u * r * .8, base - s * r - u * r * .8, base + d * L]
    return hull(pts)

W, D = "fur_white", "fur_dark"
def Pm(px, py, Y): return P(px, py, Y)
def sz(wpx, Y): return wpx * mpp(Y)

# ======================================================================= CORPS : masse blanche trapue, croupe relevée
bc = Pm(425, 515, .45)
body = sphere((.48, .85, .42), bc, seg=12, rings=8)
bmesh.ops.rotate(body, cent=bc, matrix=eul(0, 0, 0), verts=body.verts)
def body_mat(p, c):
    if c.x > .2 and math.sin(c.y * 8 + c.z * 3) > -.35 and c.z < bc.z + .3: return 1
    if c.z > bc.z + .3 and math.sin(c.y * 11) > .55: return 1
    return 0
make("body", body, (W, D), mat_fn=body_mat)
rump = Pm(455, 470, 1.1)
make("rump", sphere((.36, .38, .36), rump, seg=10, rings=7), (W, D), parent="body", mat_fn=lambda p, c: 1 if (c.x > rump.x - .05 and math.sin(c.y * 9 + c.z * 4) > .25) else 0)

# ======================================================================= TÊTE
HC = Pm(345, 468, -.55)
make("head", sphere((.34, .31, .30), HC, seg=12, rings=8), W, parent="body")
mz = Pm(332, 520, -.84)
make("muzzle", block((.42, .30, .20), mz, bev=.06, seg=2, taper=(.9, .9)), W, parent="head")
for s, nm, px in ((-1, "whisker_pad_l", 299), (1, "whisker_pad_r", 347)):
    c_ = Pm(px, 519, -1.0)
    make(nm, ovoid(c_ + Vector((-.11, 0, 0)), c_ + Vector((.11, 0, 0)), .12, .10, seg=10, rings=6), W, parent="muzzle")
make("jaw", sphere((.19, .20, .10), Pm(330, 582, -.80), seg=10, rings=6), W, parent="head")
make("mouth", sphere((.12, .07, .06), Pm(332, 548, -.98), seg=10, rings=6), "mouth_pink", parent="head", smooth=False)
make("mouth_dark", sphere((.16, .06, .08), Pm(333, 545, -.99), seg=10, rings=6), D, parent="head", smooth=False)
make("tongue", sphere((.07, .05, .025), Pm(330, 560, -1.0), seg=8, rings=5), "mouth_pink", parent="head", smooth=False)
make("nose", hull([Pm(308, 510, -1.08), Pm(336, 508, -1.08), Pm(322, 528, -1.08), Pm(304, 509, -.95), Pm(340, 506, -.95), Pm(322, 530, -.95)], bev=.008, seg=1), D, parent="muzzle", smooth=False)
# oreilles : base posée sur le crâne (rayons depuis la caméra), pointe vers le haut
for nm, tip, bl, br, bb in (("ear_l", (266, 382), (266, 452), (324, 436), (292, 418)), ("ear_r", (421, 386), (374, 436), (442, 448), (408, 420))):
    hs = []
    for q in (bl, br, bb):
        loc, nor, _, _ = BVH["head"].ray_cast(CAP["loc"], ray_px(*q)); hs.append(loc if loc is not None else P(q[0], q[1], -.5))
    mid = sum(hs, Vector()) / 3
    tp = P(tip[0], tip[1], mid.y + .02)
    pts = [tp] + [h - Vector((0, 0, .05)) for h in hs] + [h + Vector((0, .12, -.02)) for h in hs]
    make(nm, hull(pts, bev=.008, seg=1), D, parent="head")

# crinière : éclats blancs autour de la tête
sh = []
cx, cz = HC.x, HC.z
for Y, r0, ln, ang in ((-.55, .30, .30, (155, 180, 205, 230, -75, -50, -25, 0, 25)), (-.36, .32, .34, (140, 165, 190, 215, 240, -65, -40, -15, 10, 35)), (-.17, .34, .34, (150, 180, 210, -55, -25, 5)), (-.5, .30, .40, (200, 215, 230, 245, -45, -30, -15)), (-.3, .32, .40, (205, 225, 245, -40, -20)), (-.45, .26, .36, (160, 195, 225, -60, -20, 15))):
    for ad in ang:
        a_ = math.radians(ad); dx, dz = math.cos(a_), math.sin(a_)
        sg = 1 if dx > 0 else -1
        b_ = Vector((cx + dx * r0, Y, cz + dz * r0 * .9))
        tp = b_ + Vector((dx * .6 + sg * .4, .08, dz * .55 - .10)) * ln
        sh.append(shard(b_, tp, .24, .15, up=Vector((0, 1, 0))))
make("mane", merge(*sh), W, parent="head")
# chest sombre / poitrail
make("chest", sphere((.22, .22, .20), Pm(342, 622, -.5), seg=10, rings=7), D, parent="body")
make("chest_white", sphere((.26, .22, .16), Pm(340, 590, -.70), seg=10, rings=7), W, parent="chest")

# ======================================================================= PATTES
def paw(name, cpx, cpy, Y, claws, parent):
    c = Pm(cpx, cpy, Y)
    make(name + "_paw", block((.34, .34, .15), c, bev=.04, seg=2, taper=(.9, .85)), D, parent=parent)
    pcs = []
    for (px, py) in claws:
        pcs.append(claw(Pm(px, py - 20, Y - .1), (0, -.4, -.9), r=.052, L=.115))
    make(name + "_claws", merge(*pcs), "claw_cream", parent=name + "_paw")
make("leg_fl", segment(Pm(252, 585, -.70), Pm(234, 640, -.9), .22, .24, taper=(.95, 1), bev=.04, seg=2), D, parent="chest")
paw("fl", 230, 648, -.95, [(200, 664), (226, 668), (258, 668)], "leg_fl")
make("leg_fr", segment(Pm(458, 545, -.60), Pm(462, 640, -.85), .26, .28, taper=(.95, 1), bev=.04, seg=2), D, parent="chest")
paw("fr", 465, 655, -.9, [(436, 672), (466, 675), (498, 675)], "leg_fr")
make("leg_hr", segment(Pm(480, 540, .55), Pm(500, 615, .3), .22, .24, bev=.04, seg=2), D, parent="body")
paw("hr", 505, 628, .25, [(517, 636)], "leg_hr")

# ======================================================================= DENTS DE SABRE roses
for s, nm, pxs in ((-1, "fang_l", [(270, 520), (254, 565), (252, 612), (268, 645), (296, 670)]), (1, "fang_r", [(392, 522), (410, 568), (412, 612), (392, 648), (346, 670)])):
    pts, rad = smooth([Pm(px, py, -1.0) for px, py in pxs], [(.05, .04), (.09, .055), (.088, .05), (.05, .032), (.01, .01)], sub=4)
    make(nm, loft(pts, rad, n=8), "pink_fang", parent="head")
for s, nm, px in ((-1, "tooth_l", 296), (1, "tooth_r", 356)):
    pts = [Pm(px, 548, -1.0), Pm(px - s * 3, 572, -1.0)]
    make(nm, loft(pts, [(.025, .02), (.005, .005)], n=6), "claw_cream", parent="head")
make("pearl", sphere((.11, .11, .11), Pm(323, 632, -.9), seg=14, rings=10), "pearl", parent="chest")

# ======================================================================= QUEUE rayée à pointe rose
tpath = [Pm(456, 446, 1.1), Pm(454, 428, 1.1), Pm(454, 400, 1.1), Pm(457, 372, 1.1), Pm(460, 357, 1.1), Pm(461, 347, 1.1)]
for i, mt in enumerate((D, W, D, W, D)):
    make("tail_%d" % i, loft([tpath[i], tpath[i + 1]], [(.17, .17), (.17, .17)], n=10), mt, parent="rump")
hp, hr = smooth([Pm(462, 352, 1.1), Pm(467, 326, 1.1), Pm(447, 324, 1.1), Pm(418, 342, 1.1), Pm(394, 362, 1.1)], [(.15, .15), (.15, .15), (.13, .13), (.075, .075), (.012, .012)], sub=4)
make("tail_tip", loft(hp, hr, n=10), "pink_fang", parent="rump")

# ======================================================================= YEUX et marques
decal_px("eye_socket_l", "head", [(276, 474), (306, 480), (312, 502), (285, 497)], D, th=.012)
decal_px("eye_socket_r", "head", [(344, 494), (370, 477), (388, 480), (382, 498), (360, 502)], D, th=.012)
decal_px("eye_l", "head", [(282, 477), (303, 485), (308, 497), (288, 493), (278, 483)], "eye_cyan", th=.02)
decal_px("eye_r", "head", [(348, 493), (370, 480), (382, 482), (378, 492), (363, 497), (345, 497)], "eye_cyan", th=.02)
decal_px("brow_l", "head", [(275, 464), (310, 472), (311, 478), (275, 473)], W, th=.045)
decal_px("brow_r", "head", [(350, 472), (386, 464), (387, 472), (351, 478)], W, th=.045)
decal_px("mark_l", "head", [(294, 463), (298, 456), (307, 468), (303, 473)], D, th=.012)
decal_px("mark_r", "head", [(346, 462), (355, 458), (357, 465), (350, 473)], D, th=.012)

# ======================================================================= parentage (matrices à jour d'abord)
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
_zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
for o in meshes:
    if o.parent is None: o.location.z -= _zmin
CAP["loc"].z -= _zmin
bpy.context.view_layer.update()
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "smilodon_rose.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.62, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 2.2
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp = wn.new("ShaderNodeSeparateXYZ"); rp = wn.new("ShaderNodeMapRange")
rp.inputs["From Min"].default_value = 0.0; rp.inputs["From Max"].default_value = 0.42
mx2 = wn.new("ShaderNodeMix"); mx2.data_type = "RGBA"
mx2.inputs[6].default_value = (0.40, 0.58, 0.72, 1); mx2.inputs[7].default_value = (0.13, 0.42, 0.68, 1)
wl.new(tc.outputs["Generated"], sp.inputs[0]); wl.new(sp.outputs["Z"], rp.inputs["Value"]); wl.new(rp.outputs["Result"], mx2.inputs[0])
wl.new(mx2.outputs[2], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=1500); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 3000
chk.inputs["Color1"].default_value = (.085, .095, .135, 1); chk.inputs["Color2"].default_value = (.10, .11, .155, 1)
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
