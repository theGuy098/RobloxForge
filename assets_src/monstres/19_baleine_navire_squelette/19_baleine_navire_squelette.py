# Baleine-navire squelette (19) - modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 19_baleine_navire_squelette.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_19_baleine_navire_squelette")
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
ZOFF = 0.95     # décalage monde : la mâchoire basse est à z ~ 0.4 (monstre flottant)

SHIP_DZ = -.22
def make(name, bm, mats, parent=None, smooth=False, mat_fn=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if name.startswith(("ship", "mast", "finial", "yard")):
        bmesh.ops.translate(bm, vec=Vector((0, 0, SHIP_DZ)), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector((0, 0, -ZOFF)), verts=bm.verts)
    BVH[name] = BVHTree.FromBMesh(bm)
    center = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-center, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ids = list(mats) if isinstance(mats, (tuple, list)) else [mats]
    for i in ids: me.materials.append(M[i])
    if mat_fn:
        for p in me.polygons: p.material_index = mat_fn(p, p.center + center)
    if smooth:
        me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(32))
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= caméra de la capture (640x950)
CAP = dict(res=(640, 950), fov=50, yaw=76.0, pitch=8.3, dist=9.6, shift=(-0.053, 0.0),
           target=Vector((0, 0.3, 2.6 - ZOFF)), height=4.04 - ZOFF)
def cap_setup():
    y = math.radians(CAP["yaw"]); d = Vector((-math.sin(y), math.cos(y), 0))
    CAP["loc"] = CAP["target"] - d * CAP["dist"]; CAP["loc"].z = CAP["height"]
    CAP["rot"] = Euler((math.radians(90 - CAP["pitch"]), 0, y)).to_matrix()
cap_setup()
def px_dir(px, py):
    W, H = CAP["res"]; T = 2 * math.tan(math.radians(CAP["fov"]) / 2)
    dx = ((px - W / 2) / H + CAP["shift"][0]) * T; dy = ((H / 2 - py) / H + CAP["shift"][1]) * T
    return (CAP["rot"] @ Vector((dx, dy, -1))).normalized()

def px_hits(name, poly):
    tree = BVH[name]; pts = []; ns = Vector()
    for (px, py) in poly:
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], px_dir(px, py))
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); ns += nor
    return pts, ns.normalized() if ns.length else Vector((1, 0, 0))

def decal_px(name, target, poly, mat, parent=None, th=.014):
    """Décor plat : polygone en pixels de la capture, projeté depuis la caméra sur la pièce, avec épaisseur."""
    pts, n = px_hits(target, poly)
    if len(pts) < 3: return
    pts = [p + Vector((0, 0, ZOFF)) for p in pts]       # BVH est décalé, make() décale à nouveau
    make(name, hull([p + n * .004 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target)

def plane_poly(name, poly, x, mat, th=.06, parent=None, xtilt=0.0, jit=0.0, poke=False):
    """Pièce plate épaisse dont le contour (pixels) est projeté sur le plan x = const (+ pente en y)."""
    verts = []; bm = bmesh.new()
    for (px, py) in poly:
        d = px_dir(px, py); o = CAP["loc"] + Vector((0, 0, ZOFF))
        t = (x - o.x) / d.x; p = o + d * t
        verts.append(bm.verts.new(p))
    edges = [bm.edges.new((verts[i], verts[(i + 1) % len(verts)])) for i in range(len(verts))]
    res = bmesh.ops.triangle_fill(bm, edges=edges, use_beauty=True)
    faces = res["geom"]
    faces = [f for f in faces if isinstance(f, bmesh.types.BMFace)]
    if poke:
        faces = bmesh.ops.poke(bm, faces=faces)["faces"]
    if jit:
        rnd = random.Random(7)
        for v in bm.verts: v.co.x += rnd.uniform(-jit, jit)
    ex = bmesh.ops.extrude_face_region(bm, geom=faces)
    vv = [v for v in ex["geom"] if isinstance(v, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=Vector((th, 0, 0)), verts=vv)
    return bm

def on_plane(px, py, x=0.0):
    d = px_dir(px, py); o = CAP["loc"] + Vector((0, 0, ZOFF)); p = o + d * ((x - o.x) / d.x)
    return tuple(round(c, 2) for c in p)
if os.environ.get("DBG"):
    for nm, pp in {"mast_top": (285, 255), "mast_base": (270, 400), "yard_l": (235, 303), "yard_r": (380, 285), "hull_bow": (212, 405), "hull_stern_top": (462, 395),
                   "stalk_base": (475, 520), "stalk_top": (490, 380), "rib1_top": (345, 452), "rib3_bot": (440, 540), "skull_front": (86, 470), "skull_top": (200, 410),
                   "jaw_front": (87, 580), "jaw_bot": (200, 610), "flipper_root": (315, 540), "flipper_tip": (520, 650)}.items(): print("PLAN0", nm, on_plane(*pp))

# ======================================================================= formes de base
def ell(c, r, e=1.0, sub=2, f=None):
    """Ellipsoïde facetté (icosphère basse résolution), e<1 : carre les volumes. f(p) : déformation libre."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    for v in bm.verts:
        p = v.co.copy(); q = Vector([math.copysign(abs(a) ** e, a) for a in p])
        q = Vector((q.x * r[0], q.y * r[1], q.z * r[2]))
        if f: q = f(q)
        v.co = q + Vector(c)
    return bm

def loft(stations, n=10, cap=True, phase=0.0):
    """Loft d'anneaux elliptiques le long d'une trajectoire : stations = [(centre, rx, rz), ...]."""
    bm = bmesh.new(); rings = []
    pts = [Vector(s[0]) for s in stations]
    for i, (c, rx, rz) in enumerate(stations):
        a = pts[max(i - 1, 0)]; b = pts[min(i + 1, len(pts) - 1)]
        t = (b - a).normalized(); X = Vector((1, 0, 0))
        u = (X - t * X.dot(t)).normalized(); v = t.cross(u)
        rings.append([bm.verts.new(Vector(c) + u * rx * math.cos(2 * math.pi * k / n + phase) + v * rz * math.sin(2 * math.pi * k / n + phase)) for k in range(n)])
    for i in range(len(rings) - 1):
        for k in range(n):
            k2 = (k + 1) % n
            bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
    if cap:
        for ring, (c, _, _) in ((rings[0], stations[0]), (rings[-1], stations[-1])):
            cv = bm.verts.new(Vector(c))
            for k in range(n): bm.faces.new((ring[k], ring[(k + 1) % n], cv))
    return bm

def rib_band(y, w, rx, rz, cz, th, n=22, tilt=0.0, a0=0.0, a1=2 * math.pi, xo=0.0, taper=0.0, off=0.0):
    """Anneau osseux : section hexagonale (largeur w en y, épaisseur th) balayée autour d'une ellipse en XZ."""
    bm = bmesh.new(); sec = [(-w / 2, 0), (-w * .35, th * .5), (w * .35, th * .5), (w / 2, 0), (w * .35, -th * .5), (-w * .35, -th * .5)]
    closed = abs((a1 - a0) - 2 * math.pi) < 1e-6
    m = n if closed else n + 1; rings = []
    for i in range(m):
        a = a0 + (a1 - a0) * i / n
        ca, sa = math.cos(a), math.sin(a)
        e = Vector((rx * ca, 0, rz * sa)); nrm = Vector((rz * ca, 0, rx * sa)).normalized()
        tt = (i / n) * 2 - 1; k_ = 1 - taper * abs(tt) ** 2
        row = []
        for (dy, dr) in sec:
            p = Vector((xo, y, cz)) + e + nrm * (dr * k_ + off) + Vector((0, dy * k_, 0))
            row.append(bm.verts.new(p))
        rings.append(row)
    cnt = n if closed else n
    for i in range(cnt):
        A, B = rings[i], rings[(i + 1) % m]
        for j in range(len(sec)):
            j2 = (j + 1) % len(sec)
            bm.faces.new((A[j], B[j], B[j2], A[j2]))
    if not closed:
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    if tilt:
        bmesh.ops.rotate(bm, cent=Vector((xo, y, cz)), matrix=Matrix.Rotation(math.radians(tilt), 3, 'X'), verts=bm.verts)
    return bm

def cone(base, tip, r, n=5):
    bm = bmesh.new(); base, tip = Vector(base), Vector(tip)
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=0.0, depth=(tip - base).length)
    bmesh.ops.translate(bm, vec=Vector((0, 0, (tip - base).length / 2)), verts=bm.verts)
    return place(bm, base, frame(base, tip, Vector((0, 1, 0)) if abs((tip - base).normalized().y) < .9 else Vector((1, 0, 0))))

def prism(a, b, w, d, up=Vector((1, 0, 0)), bev=.008):
    return segment(a, b, w, d, bev=bev, seg=1, up=up)

# ======================================================================= CORPS : loft de la queue + tronc
body = loft([((0, -.7, 2.55), .62, .46), ((0, -.1, 2.54), .66, .47), ((0, .55, 2.56), .62, .46), ((0, 1.05, 2.66), .40, .38),
             ((0, 1.32, 2.95), .24, .24), ((0, 1.46, 3.35), .17, .17), ((0, 1.52, 3.75), .15, .15)], n=10)
make("body_core", body, "body_slate")

# ======================================================================= TÊTE : crâne carré, mâchoire basse, bouche, dents
def skull_shape(q):
    q = Vector(q)
    # museau carré, dessus plat qui descend vers l'arrière
    if q.z > 0: q.z *= (1 - .25 * max(0, (q.y + 1.2) / 1.2))
    return q
skull = ell((0, -1.17, 2.82), (.80, 1.18, .62), e=.72, sub=2, f=skull_shape)
make("skull", skull, "bone_white")
make("jaw_low", ell((0, -1.12, 1.76), (.70, 1.17, .30), e=.65, sub=2), "body_dark")
make("mouth_dark", ell((0, -1.2, 2.12), (.44, .98, .22), e=.8, sub=1), "body_dark", parent="skull")
make("mouth_glow", ell((0, -1.2, 2.10), (.54, .98, .13), e=.8, sub=1), "glow_turq", parent="mouth_dark")
up, lo_ = [], []
def rim_x(y): return .60 * max(0.05, 1 - ((y + 1.2) / 1.22) ** 2) ** .38
LU = (.38, .30, .42, .28, .36, .30, .40)
for i in range(7):
    y = -2.05 + i * .27; L = LU[i]
    for s_ in (-1, 1):
        x = s_ * rim_x(y)
        up.append(cone((x, y, 2.36), (x, y + .03, 2.36 - L * .9), .09))
        lo_.append(cone((x * .98, y + .12, 2.04), (x * .98, y + .12, 2.04 + L * .85), .08))
for k, x in enumerate((-.28, -.09, .10, .29)):
    up.append(cone((x, -2.2, 2.38), (x, -2.21, 2.08), .085))
    lo_.append(cone((x + .09, -2.15, 2.04), (x + .09, -2.16, 2.32), .08))
make("teeth_up", merge(*up), "tooth_white", parent="skull")
make("teeth_low", merge(*lo_), "tooth_white", parent="jaw_low")
make("fin_chin", hull([(-.15, -.55, 1.55), (.15, -.55, 1.55), (-.12, -.15, 1.55), (.12, -.15, 1.55), (0, -.38, .95),
                       (-.08, -.55, 1.40), (.08, -.55, 1.40)]), "body_slate", parent="jaw_low")

# ======================================================================= CÔTES et bandes lumineuses
for i, (y, rx, rz, cz) in enumerate(((0.12, .70, .52, 2.55), (.52, .68, .50, 2.56), (.92, .60, .46, 2.60))):
    make("rib_%d" % (i + 1), rib_band(y, .25, rx, rz, cz, .12, n=16, tilt=14, a0=-1.45, a1=1.35, taper=.6, off=.09), "bone_white", parent="body_core")
for i, (y, rx, rz, cz) in enumerate(((.32, .67, .49, 2.555), (.72, .64, .48, 2.57), (1.10, .52, .41, 2.64))):
    make("glow_%d" % (i + 1), rib_band(y, .09, rx, rz, cz, .05, n=16, tilt=14, a0=-1.2, a1=1.2, taper=.3, off=.03), "glow_turq", parent="body_core")

# ======================================================================= FLIPPER, queue
FLIP = [(312, 534), (345, 528), (400, 546), (450, 574), (500, 608), (522, 640), (514, 654), (470, 642), (420, 622), (370, 594), (326, 572), (310, 552)]
make("flipper", plane_poly("flip", FLIP, .72, "belly_grey", th=.16), "belly_grey", parent="body_core")
FL = [(752, 155), (805, 152), (835, 170), (880, 166), (915, 176), (960, 190), (1000, 172), (1040, 158), (1090, 148), (1145, 143),
      (1100, 176), (1062, 190), (1040, 176), (1000, 206), (985, 190), (935, 236), (900, 262), (872, 300), (846, 302), (812, 256), (790, 226), (780, 196)]
FLp = [(x / 2 + 60, y / 2 + 230) for x, y in FL]
make("fluke", plane_poly("fluke", FLp, -.12, "body_slate", th=.26), "body_slate", parent="body_core")

# ======================================================================= BATEAU sur le dos
HZ = 3.35
hull_pts = []
for (y, w, zt, zb) in ((-1.15, .10, 3.55, 3.40), (-.8, .32, 3.40, 3.12), (-.1, .40, 3.36, 3.02), (.7, .40, 3.40, 3.04), (1.2, .30, 3.55, 3.20)):
    hull_pts += [(-w, y, zt), (w, y, zt), (-w * .55, y, zb), (w * .55, y, zb)]
make("ship_hull", hull(hull_pts, bev=.015, seg=1), "wood", parent="body_core")
make("ship_deck", hull([(-.34, -.85, 3.40), (.34, -.85, 3.40), (-.34, 1.1, 3.43), (.34, 1.1, 3.43),
                        (-.34, -.85, 3.44), (.34, -.85, 3.44), (-.34, 1.1, 3.47), (.34, 1.1, 3.47)]), "wood_light", parent="ship_hull")
rails = []
for s in (-1, 1):
    rails.append(prism((s * .41, -.95, 3.52), (s * .42, 1.1, 3.60), .04, .13))
    rails.append(prism((s * .43, -.9, 3.34), (s * .44, 1.1, 3.38), .035, .08))
    rails.append(prism((s * .46, -.85, 3.22), (s * .46, 1.0, 3.27), .03, .08))
    for yy in (-.7, -.3, .1, .5, .9):
        rails.append(prism((s * .41, yy, 3.40), (s * .41, yy, 3.64), .05, .05))
make("ship_rails", merge(*rails), "wood_dark", parent="ship_hull")
planks = []
for s in (-1, 1):
    planks.append(prism((s * .45, -.1, 3.30), (s * .45, 1.15, 3.33), .04, .09))
make("ship_planks", merge(*planks), "wood_light", parent="ship_hull")
make("ship_stern", hull([(-.3, .55, 3.45), (.3, .55, 3.45), (-.3, 1.22, 3.5), (.3, 1.22, 3.5),
                         (-.3, .55, 3.78), (.3, .55, 3.78), (-.3, 1.22, 3.84), (.3, 1.22, 3.84)], bev=.012, seg=1), "wood", parent="ship_hull")
make("ship_stern_deck", hull([(-.34, .5, 3.78), (.34, .5, 3.78), (-.34, 1.25, 3.84), (.34, 1.25, 3.84),
                              (-.34, .5, 3.84), (.34, .5, 3.84), (-.34, 1.25, 3.90), (.34, 1.25, 3.90)], bev=.01, seg=1), "wood_light", parent="ship_stern")
rnd = random.Random(11)
pl = []
for k in range(9):
    s_ = -1 if k % 2 else 1; zz = 3.02 + .075 * (k // 2) + rnd.uniform(0, .03); y0 = rnd.uniform(-.9, .2); y1 = y0 + rnd.uniform(.5, 1.1)
    pl.append(prism((s_ * (.43 + rnd.uniform(0, .05)), y0, zz), (s_ * (.43 + rnd.uniform(0, .05)), min(y1, 1.2), zz + .02), .045, .075))
for yy in (-.55, -.05, .35, .8, 1.15):
    pl.append(prism((-.42, yy, 3.55), (.42, yy, 3.57), .04, .05))
for s_ in (-1, 1):
    pl.append(prism((s_ * .40, .35, 3.78), (s_ * .40, 1.22, 3.88), .04, .12))
    for yy in (.5, .8, 1.1):
        pl.append(prism((s_ * .40, yy, 3.82), (s_ * .40, yy, 3.98), .045, .045))
    pl.append(prism((s_ * .40, .5, 3.96), (s_ * .40, 1.15, 4.0), .04, .06))
    pl.append(prism((s_ * .38, -.95, 3.45), (s_ * .38, -.2, 3.5), .04, .1))
make("ship_planks2", merge(*pl), "wood_light", parent="ship_hull")
make("ship_cabin", hull([(-.26, -.12, 3.45), (.26, -.12, 3.45), (-.26, .3, 3.45), (.26, .3, 3.45),
                         (-.22, -.12, 3.62), (.22, -.12, 3.62), (-.22, .3, 3.64), (.22, .3, 3.64)], bev=.01, seg=1), "wood", parent="ship_hull")
make("ship_bowsprit", prism((0, -1.35, 3.62), (0, -.7, 3.52), .05, .05), "wood_dark", parent="ship_hull")
MY = -.55
make("mast", merge(prism((0, MY, 3.4), (0, MY, 4.50), .09, .09, bev=.012),
                   prism((0, MY, 4.38), (0, MY, 4.60), .14, .14, bev=.015)), "wood_dark", parent="ship_hull")
make("finial", merge(cone((0, MY, 4.58), (0, MY, 4.98), .10, n=4), cone((.04, MY, 4.62), (.06, MY, 4.9), .05, n=4),
                     prism((0, MY, 4.48), (0, MY, 4.62), .18, .18, bev=.02)), "wood_light", parent="mast")
make("yard", prism((0, -1.0, 4.47), (0, .5, 4.66), .045, .07, up=Vector((1, 0, 0))), "wood_light", parent="mast")
# voile déchirée (contour pixel de la capture) et emblème
SAIL = [(232, 303), (290, 294), (352, 285), (345, 305), (330, 325), (348, 350), (318, 356), (300, 372), (275, 378), (258, 388),
        (225, 380), (200, 392), (170, 394), (155, 392), (172, 382), (190, 372), (168, 366), (190, 350), (215, 338), (212, 322), (232, 312)]
make("sail", plane_poly("sail", SAIL, .10, "sail_red", th=.07, jit=.05, poke=True), "sail_red", parent="mast")
EMBZ = [(248, 240), (285, 228), (330, 232), (372, 242), (420, 222), (470, 205), (505, 195), (500, 225), (480, 255), (450, 270), (420, 268),
        (405, 300), (395, 340), (385, 360), (372, 350), (368, 310), (350, 282), (310, 278), (275, 270), (250, 255)]
EMB = [(x / 3 + 150, y / 3 + 240) for x, y in EMBZ]
make("sail_emblem", plane_poly("emb", EMB, .17, "emblem_white", th=.03), "emblem_white", parent="sail")

# ======================================================================= ŒIL et décors projetés depuis la caméra
EYE = [(208, 475), (225, 466), (262, 462), (295, 462), (297, 470), (278, 481), (260, 489), (232, 487)]
decal_px("eye_socket", "skull", [(204, 476), (224, 460), (300, 455), (303, 472), (262, 494), (232, 492)], "body_dark", th=.02)
decal_px("eye", "skull", EYE, "glow_turq", th=.035)
decal_px("eye_far", "skull", [(135, 493), (150, 491), (150, 500), (136, 502)], "body_dark", th=.02)
decal_px("eye_brow", "skull", [(205, 463), (298, 455), (300, 460), (212, 470)], "body_dark", th=.015)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "baleine_navire_squelette.blend"))
# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
GZ = -1.6; GSCALE = 60; GC1 = (.15, .18, .30, 1); GC2 = (.10, .12, .22, 1)
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.86, 0.80, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Object"], sp.inputs[0]); wl.new(sp.outputs["Z"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = .0; ramp.color_ramp.elements[0].color = (.445, .644, .737, 1)
ramp.color_ramp.elements[1].position = .5; ramp.color_ramp.elements[1].color = (.20, .50, .72, 1)
wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=300); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = GSCALE
chk.inputs["Color1"].default_value = GC1; chk.inputs["Color2"].default_value = GC2
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); ground.location.z = GZ; scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.1; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = Vector((-.55, .35, -.75)).to_track_quat("-Z", "Y").to_euler()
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
views = {"face": Vector((0, -Dd, 0)), "profil": Vector((Dd, 0, 0)),
         "dessus": Vector((0, -0.001, Dd)), "trois_quarts": Vector((Dd * .7, -Dd * .7, size * .8))}
for name, pos in views.items():
    if name not in only: continue
    cam = bpy.data.cameras.new("cam_" + name); cam.type = "ORTHO"; cam.ortho_scale = size * 1.15
    co = bpy.data.objects.new("cam_" + name, cam); co.location = center + pos
    scene.collection.objects.link(co)
    tr = co.constraints.new("TRACK_TO"); tr.target = tgt; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
    shoot(name, co, (640, 640))
print("rendu OK", out_dir)
