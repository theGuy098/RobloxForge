# Baleine-navire étoilée (25) - modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 25_baleine_navire_etoile.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_25_baleine_navire_etoile")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec + 2 teintes lues sur la capture)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

PAL = [dict(c) for c in spec["palette"]]
PAL += [dict(id="emblem_cream", hex="#EBDD9A", finish="matte"), dict(id="frost", hex="#8FD6F2", finish="matte"),
        dict(id="fin_blue", hex="#2A58C8", finish="matte"), dict(id="tooth_white", hex="#EEF4FA", finish="matte"),
        dict(id="sail_violet", hex="#4A32B2", finish="matte"), dict(id="star_white", hex="#FFFFFF", finish="emissive")]
M = {}
for c in PAL:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .4, "metal": .35, "emissive": .6}[c["finish"]]
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .6
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0
    M[c["id"]] = m

# ======================================================================= outils bmesh (coordonnées monde)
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
THETA = math.radians(-15.0)        # lacet du corps : le museau vise vers la gauche de la capture
OFF = Vector((0.0, 0.0, -0.3))      # décalage monde du corps
def whale_xf(bm):
    R = Matrix.Rotation(THETA, 4, 'Z'); bmesh.ops.transform(bm, matrix=Matrix.Translation(OFF) @ R, verts=bm.verts)

def make(name, bm, mats, parent=None, smooth=False, mat_fn=None, rot=True, flat_mats=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if rot: whale_xf(bm)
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
CAP = dict(res=(640, 950), fov=50, yaw=0.0, pitch=8.7, dist=8.5, shift=(0.0, 0.0), target=Vector((0, 0, 1.7)))
def cap_setup():
    y = math.radians(CAP["yaw"]); d = Vector((-math.sin(y), math.cos(y), 0))
    CAP["loc"] = CAP["target"] - d * CAP["dist"]; CAP["loc"].z = CAP["target"].z + CAP["dist"] * math.tan(math.radians(CAP["pitch"]))
    CAP["rot"] = Euler((math.radians(90 - CAP["pitch"]), 0, y)).to_matrix()
cap_setup()
def px_dir(px, py):
    W, H = CAP["res"]; T = 2 * math.tan(math.radians(CAP["fov"]) / 2)
    dx = ((px - W / 2) / H + CAP["shift"][0]) * T; dy = ((H / 2 - py) / H + CAP["shift"][1]) * T
    return (CAP["rot"] @ Vector((dx, dy, -1))).normalized()

def Wp(px, py, y):
    """Point monde du pixel (px,py) sur le plan y = const."""
    d = px_dir(px, py); o = CAP["loc"]; return o + d * ((y - o.y) / d.y)

def px_hits(name, poly):
    tree = BVH[name]; pts = []; ns = Vector()
    for (px, py) in poly:
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], px_dir(px, py))
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); ns += nor
    return pts, ns.normalized() if ns.length else Vector((1, 0, 0))

def decal_px(name, target, poly, mat, parent=None, th=.014):
    pts, n = px_hits(target, poly)
    if len(pts) < 3: return
    make(name, hull([p + n * .004 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, rot=False)

def plane_poly_y(poly, y, th=.1, jit=0.0, poke=False, slope=0.0, seed=7):
    """Pièce plate épaisse : contour en pixels projeté sur le plan y = const (pente `slope` en y par x), extrudée en +y."""
    bm = bmesh.new(); verts = []
    for (px, py) in poly:
        p = Wp(px, py, y)
        if slope: p = Wp(px, py, y + slope * (Wp(px, py, y).x))
        verts.append(bm.verts.new(p))
    edges = [bm.edges.new((verts[i], verts[(i + 1) % len(verts)])) for i in range(len(verts))]
    res = bmesh.ops.triangle_fill(bm, edges=edges, use_beauty=True)
    faces = [f for f in res["geom"] if isinstance(f, bmesh.types.BMFace)]
    if poke: faces = bmesh.ops.poke(bm, faces=faces)["faces"]
    if jit:
        rnd = random.Random(seed)
        for v in bm.verts: v.co.y += rnd.uniform(-jit, jit)
    ex = bmesh.ops.extrude_face_region(bm, geom=faces)
    vv = [v for v in ex["geom"] if isinstance(v, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=Vector((0, th, 0)), verts=vv)
    return bm

if os.environ.get("DBG"):
    for nm, pp in {"skull_c": (290, 520), "skull_L": (170, 490), "skull_R": (410, 490), "skull_top": (290, 455), "deck_c": (330, 430), "jaw_bot": (285, 690)}.items():
        print("PLAN", nm, [tuple(round(c, 2) for c in Wp(*pp, y)) for y in (-0.5, 0.0)])

# ======================================================================= formes de base
def ell(c, r, e=1.0, sub=2, f=None):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    for v in bm.verts:
        p = v.co.copy(); q = Vector([math.copysign(abs(a) ** e, a) for a in p])
        q = Vector((q.x * r[0], q.y * r[1], q.z * r[2]))
        if f: q = f(q)
        v.co = q + Vector(c)
    return bm

def loft(stations, n=10, cap=True, phase=0.0):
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

def cone(base, tip, r, n=5):
    bm = bmesh.new(); base, tip = Vector(base), Vector(tip)
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=0.0, depth=(tip - base).length)
    bmesh.ops.translate(bm, vec=Vector((0, 0, (tip - base).length / 2)), verts=bm.verts)
    return place(bm, base, frame(base, tip, Vector((0, 1, 0)) if abs((tip - base).normalized().y) < .9 else Vector((1, 0, 0))))

def prism(a, b, w, d, up=Vector((1, 0, 0)), bev=.008):
    return segment(a, b, w, d, bev=bev, seg=1, up=up)

# ======================================================================= CORPS (loft) : cou sombre derrière la tête, tronc, pédoncule relevé
body = loft([((0, -.3, 1.45), .95, .85), ((0, .5, 1.55), .95, .85), ((0, 1.3, 1.65), .78, .75), ((0, 2.0, 1.85), .52, .52),
             ((-.05, 2.5, 2.35), .34, .34), ((-.1, 2.75, 3.0), .27, .27), ((-.1, 2.85, 3.3), .2, .2)], n=10)
make("body_core", body, "navy_mid")
make("belly", ell((0, .3, 1.05), (.80, 1.5, .45), e=.8, sub=2), "navy_dark", parent="body_core")

# ======================================================================= TÊTE : crâne blanc facetté, museau en pointe, mâchoire basse, gueule, dents
def skull_shape(q):
    q = Vector(q)
    if q.z < -.30: q.z = -.30 + (q.z + .30) * .15      # dessous du crâne presque plat
    if q.y < 0:                                   # museau : arête centrale qui descend en pointe vers l'avant
        k = min(1.0, -q.y / .8)
        w_ = max(0.0, 1 - abs(q.x) / .50); q.z -= .42 * k ** 1.5 * w_; q.y -= .10 * k * w_
    return q
make("head_top", ell((0, -.75, 1.86), (.94, .95, .50), e=.58, sub=2, f=skull_shape), "white_skin", parent="body_core")
def jaw_shape(q):
    q = Vector(q)
    if q.z < 0: q.z *= 1.0
    return q
make("lower_jaw", ell((0, -.78, .90), (.82, .86, .36), e=.5, sub=2), "navy_dark", parent="head_top")
make("mouth_gap", ell((0, -.82, 1.28), (.74, .84, .20), e=.8, sub=1), "mouth_dark", parent="lower_jaw")
make("mouth_glow", ell((0, -.95, 1.26), (.40, .55, .13), e=.8, sub=1), "tooth_cyan", parent="mouth_gap")

ups, los, upc, loc_ = [], [], [], []
for i, s in enumerate((-1, 1)):
    pass
def mouth_pt(phi, rx, ry, cy):
    return (rx * math.sin(phi), cy - ry * math.cos(phi))
NT = 11
for i in range(NT):
    phi = -1.35 + 2.7 * i / (NT - 1); L = .30 + .24 * math.cos(phi * 1.5)
    x, y = mouth_pt(phi, .76, .84, -.80)
    cyan = abs(phi) < .42
    ups_t = cone((x, y, 1.50), (x, y - .02, 1.50 - L * .7), .13, n=5)
    lo_t = cone((x * .93, y + .08, 1.12), (x * .93, y + .06, 1.12 + L * 1.1), .13, n=5)
    (upc if cyan else ups).append(ups_t); (loc_ if cyan else los).append(lo_t)
make("teeth_up_white", merge(*ups), "tooth_white", parent="head_top")
make("teeth_up_cyan", merge(*upc), "tooth_cyan", parent="head_top")
make("teeth_low_white", merge(*los), "tooth_white", parent="lower_jaw")
make("teeth_low_cyan", merge(*loc_), "tooth_cyan", parent="lower_jaw")

# ======================================================================= PONT violet, rambardes dorées, mât, couronne
DZ = 2.20
fl = hull([(-.46, -.75, DZ), (.46, -.75, DZ), (-.52, -.2, DZ), (.52, -.2, DZ), (-.52, .9, DZ), (.52, .9, DZ), (-.40, 1.5, DZ), (.40, 1.5, DZ),
           (-.46, -.75, DZ + .08), (.46, -.75, DZ + .08), (-.52, .9, DZ + .08), (.52, .9, DZ + .08), (-.40, 1.5, DZ + .08), (.40, 1.5, DZ + .08)], bev=.01, seg=1)
make("back_deck", fl, "purple_dark", parent="body_core")
walls, rails, posts = [], [], []
for s_ in (-1, 1):
    walls.append(prism((s_ * .5, -.75, DZ + .12), (s_ * .52, .9, DZ + .12), .13, .38, bev=.012))
    walls.append(prism((s_ * .52, .9, DZ + .12), (s_ * .40, 1.5, DZ + .12), .13, .38, bev=.012))
    rails.append(prism((s_ * .5, -.75, DZ + .42), (s_ * .52, .9, DZ + .46), .12, .11))
    rails.append(prism((s_ * .52, .9, DZ + .46), (s_ * .40, 1.5, DZ + .52), .12, .11))
    rails.append(prism((s_ * .5, -.6, DZ + .15), (s_ * .52, .8, DZ + .16), .05, .05))
    for yy in (-.55, -.15, .25, .65, 1.05):
        posts.append(prism((s_ * .56, yy, DZ + .05), (s_ * .56, yy, DZ + .46), .12, .12))
walls.append(prism((-.46, -.75, DZ + .12), (.46, -.75, DZ + .12), .07, .36, up=Vector((0, 1, 0)), bev=.01))
walls.append(prism((-.40, 1.5, DZ + .12), (.40, 1.5, DZ + .12), .07, .36, up=Vector((0, 1, 0)), bev=.01))
rails.append(prism((-.46, -.78, DZ + .40), (.46, -.78, DZ + .40), .10, .10, up=Vector((0, 1, 0))))
rails.append(prism((-.40, 1.5, DZ + .48), (.40, 1.5, DZ + .48), .10, .10, up=Vector((0, 1, 0))))
rails.append(prism((-.5, .2, DZ + .16), (.5, .2, DZ + .16), .06, .06, up=Vector((0, 1, 0))))
make("deck_walls", merge(*walls), "purple_hull", parent="back_deck")
make("deck_rails", merge(*rails), "gold", parent="back_deck")
make("deck_posts", merge(*posts), "purple_hull", parent="back_deck")
MY = .2
MX = -.14
CY = -.22      # la couronne passe devant la voile ; le mât, lui, reste derrière
make("mast", merge(prism((MX, MY, DZ + .05), (MX, MY, DZ + .95), .17, .17, bev=.015), prism((MX, MY, DZ + .05), (MX, MY - .3, DZ + .05), .12, .12)), "gold", parent="back_deck")
make("crown", merge(prism((MX, CY, DZ + 1.12), (MX, CY, DZ + 1.34), .15, .15, bev=.02),
                    prism((MX, CY, DZ + 1.0), (MX, CY, DZ + 1.14), .19, .19, bev=.015),
                    cone((MX, CY, DZ + 1.30), (MX, CY, DZ + 1.62), .08, n=4),
                    cone((MX + .06, CY, DZ + 1.30), (MX + .10, CY, DZ + 1.52), .04, n=3),
                    cone((MX - .06, CY, DZ + 1.30), (MX - .10, CY, DZ + 1.52), .04, n=3),
                    cone((MX, CY + .06, DZ + 1.30), (MX, CY + .07, DZ + 1.50), .04, n=3)), "gold", parent="mast")

# ======================================================================= VOILE, emblème, vergue (contours lus sur la capture, plan face caméra)
def Zc(pts, k=3, ox=130, oy=220): return [(x / k + ox, y / k + oy) for x, y in pts]
SAIL = Zc([(700, 205), (640, 225), (560, 235), (500, 230), (430, 245), (370, 262), (375, 300), (330, 340), (300, 370), (250, 420), (200, 440), (190, 455),
           (240, 465), (140, 500), (190, 520), (150, 560), (250, 575), (125, 635), (210, 610), (300, 590), (380, 565), (470, 540), (540, 500),
           (560, 460), (600, 440), (660, 400), (720, 360), (770, 330), (760, 290), (740, 250), (720, 225)])
SY = -.05
make("sail", plane_poly_y(SAIL, SY, th=.10, jit=.03, poke=True), "sail_violet", rot=False, parent="mast")
EMB = Zc([(365, 320), (410, 330), (470, 345), (520, 320), (570, 300), (610, 270), (645, 258), (640, 300), (610, 370), (570, 420), (545, 455), (535, 420),
          (520, 400), (470, 385), (420, 370), (385, 345)])
make("sail_emblem", plane_poly_y(EMB, SY - .06, th=.07), "emblem_cream", rot=False, parent="sail")
YARD = [(365, 262), (430, 252), (500, 245), (500, 255), (430, 262), (368, 272)]
YARD2 = [(700, 193), (815, 187), (815, 197), (700, 212)]
make("yard", merge(plane_poly_y(Zc(YARD), SY - .1, th=.06), plane_poly_y(Zc(YARD2), SY - .1, th=.06)), "gold", rot=False, parent="mast")

# ======================================================================= QUEUE : pédoncule (dans le loft) et deux lobes de nageoire caudale
FLK = Zc([(365, 42), (425, 60), (470, 120), (500, 50), (560, 45), (610, 75), (700, 135), (760, 150), (830, 110), (870, 85), (930, 95), (960, 110), (1020, 60),
          (1100, 55), (1130, 100), (1200, 55), (1190, 80), (1130, 140), (1040, 205), (930, 260), (840, 310), (790, 360), (745, 300), (700, 260),
          (650, 215), (600, 180), (540, 160), (500, 190), (470, 215), (440, 170), (400, 100)])
make("fluke", plane_poly_y(FLK, 2.55, th=.30, jit=.06, poke=True), "navy_mid", rot=False, parent="body_core")

# ======================================================================= NAGEOIRES PECTORALES et crête claire
FR = Zc([(770, 440), (880, 400), (1000, 430), (1100, 480), (1230, 520), (1300, 560), (1290, 580), (1180, 610), (1060, 600), (960, 570), (860, 540), (770, 520)], k=3, ox=130, oy=430)
make("pec_fin_R", plane_poly_y(FR, .55, th=.22, jit=.04, poke=True), "fin_blue", rot=False, parent="body_core")
FL_ = Zc([(35, 500), (60, 450), (120, 410), (180, 385), (200, 440), (170, 500), (100, 530), (50, 525)], k=3, ox=130, oy=430)
make("pec_fin_L", plane_poly_y(FL_, -.45, th=.18, jit=.03, poke=True), "fin_blue", rot=False, parent="body_core")
for i, (dx, dy) in enumerate(((0, 0), (14, 8), (28, 18))):
    FRILL = [(398 + dx, 478 + dy), (418 + dx, 458 + dy), (434 + dx, 490 + dy), (438 + dx, 540 + dy), (424 + dx, 560 + dy), (404 + dx, 540 + dy)]
    make("frill_%d" % (i + 1), plane_poly_y(FRILL, .25 + .05 * i, th=.04), "frost", rot=False, parent="body_core")

# ======================================================================= étoiles (petits éclats blancs de la capture)
def star_at(p, r=.024):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r)
    return place(bm, p)
st = [star_at(Wp(px, py, SY - .14)) for (px, py) in ((255, 354), (263, 380), (300, 371), (342, 356), (385, 362), (368, 344), (250, 393), (233, 393), (267, 320))]
st += [star_at(Wp(px, py, 2.50), .04) for (px, py) in ((445, 265), (440, 279), (510, 255), (420, 252), (438, 252), (400, 250))]
make("stars_sky", merge(*st), "star_white", rot=False, parent="sail")
for k, (px, py) in enumerate(((227, 653), (292, 663), (210, 640), (347, 623), (385, 640), (250, 676))):
    pts, n = px_hits("lower_jaw", [(px, py)])
    if pts: make("star_jaw_%d" % k, star_at(pts[0] + n * .02, .03), "star_white", rot=False, parent="lower_jaw")

# ======================================================================= ŒIL (décors projetés)
decal_px("eye_socket", "head_top", [(328, 522), (346, 495), (382, 481), (396, 490), (392, 516), (356, 540)], "mouth_dark", th=.03)
decal_px("eye", "head_top", [(338, 520), (352, 502), (380, 490), (390, 497), (384, 512), (360, 530)], "eye_cyan", th=.05)
decal_px("eye_far", "head_top", [(196, 548), (212, 545), (216, 556), (198, 558)], "mouth_dark", th=.03)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "baleine_navire_etoile.blend"))
# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
GZ = -0.55; GSCALE = 75; GC1 = (.14, .17, .27, 1); GC2 = (.10, .125, .21, 1)
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.55, 0.62, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Object"], sp.inputs[0]); wl.new(sp.outputs["Z"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = .0; ramp.color_ramp.elements[0].color = (.30, .62, .78, 1)
ramp.color_ramp.elements[1].position = .5; ramp.color_ramp.elements[1].color = (.15, .45, .72, 1)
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
