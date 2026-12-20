# Requin violet à planète (monstre 23) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 23_requin_violet_planete.py -- <dossier_fiche> <dossier_sortie> [vues]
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
coll = bpy.data.collections.new("monster_23_requin_violet_planete")
scene.collection.children.link(coll)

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
        b.inputs["Emission Strength"].default_value = 1.0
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
CAP = dict(res=(640, 950), fov=40, dist=6.6, height=1.8, pitch=6.7, yaw=0.0, shift=(-0.055, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

# ======================================================================= POSE (racine) : le requin regarde vers -Y en local
POSE = dict(yaw=-28.0, pitch=-8.0, roll=-8.0, loc=(0, 0, 0))
root = bpy.data.objects.new("shark_root", None); coll.objects.link(root)
root.rotation_euler = (math.radians(POSE["pitch"]), math.radians(POSE["roll"]), math.radians(POSE["yaw"]))
root.location = POSE["loc"]; root.scale = (.88, .88, .88)

def loft(stations, n=16):
    """Surface fermée : anneaux elliptiques (y, cx, cz, rx, rz, jaw) ; jaw = avancée de la mâchoire inférieure."""
    bm = bmesh.new(); rings = []
    for (y, cx, cz, rx, rz, jaw) in stations:
        ring = []
        for k in range(n):
            t = 2 * math.pi * k / n
            ring.append(bm.verts.new((cx + rx * math.cos(t), y - jaw * max(0, -math.sin(t)), cz + rz * math.sin(t))))
        rings.append(ring)
    tags = []
    for i in range(len(rings) - 1):
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k])); tags.append((i, k))
    bm.faces.new(rings[0][::-1]); tags.append((-1, 0))
    bm.faces.new(rings[-1]); tags.append((99, 0))
    return bm, tags

N = 12
ST = [   # torse + pédoncule (fermé), de la queue vers la tête
    (2.00, 0, 1.52, .06, .08, 0),
    (1.75, 0, 1.48, .17, .24, 0),
    (1.40, 0, 1.40, .30, .38, 0),
    (1.00, 0, 1.32, .50, .52, 0),
    (.55, 0, 1.25, .72, .66, 0),
    (.10, 0, 1.22, .86, .74, 0),
    (-.35, 0, 1.22, .90, .76, 0),
    (-.60, 0, 1.22, .80, .66, 0),
]
def st_at(y):
    for a, b in zip(ST[:-1], ST[1:]):
        if b[0] <= y <= a[0]:
            t = (a[0] - y) / (a[0] - b[0]); return [a[i] + (b[i] - a[i]) * t for i in range(6)]
    return ST[-1]
bm, tags = loft(ST, N)
def body_mat(p, c):
    return 1 if p.normal.z < -.45 else 0
make("shark_body", bm, ("shark_dark", "shark_mid"), mat_fn=body_mat)

# ---- crâne massif : 3 hulls facettés (centre + 2 joues), l'arche de la gueule reste ouverte
def skull_mat(p, c):
    return 1 if p.normal.z < -.5 else 0
EDGE = [(-.95, -1.02, 1.36), (-.5, -1.22, 1.72), (0, -1.32, 1.80), (.5, -1.22, 1.72), (.95, -1.02, 1.36)]
def edge_pt(x):
    ax = abs(x); pts = EDGE[2:]
    for a, b in zip(pts[:-1], pts[1:]):
        if a[0] <= ax <= b[0]:
            t = (ax - a[0]) / (b[0] - a[0]); return Vector((x, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t))
    return Vector((x, pts[-1][1], pts[-1][2]))
top = [(-.55, -1.45, 1.88), (.55, -1.45, 1.88), (0, -1.6, 1.8), (-.9, -.7, 2.0), (.9, -.7, 2.0), (0, -.9, 2.14),
       (-1.0, -.1, 1.92), (1.0, -.1, 1.92), (0, 0, 2.14)]
cen = hull(top + [(-.5, -1.22, 1.72), (.5, -1.22, 1.72), (0, -1.32, 1.8), (-.5, .1, 1.4), (.5, .1, 1.4)], bev=.03, seg=1)
parts = [cen]
for s in (-1, 1):
    parts.append(hull([(s * 1.0, -.1, 1.92), (s * .9, -.7, 2.0), (s * .55, -1.45, 1.88), (s * .5, -1.22, 1.72), (s * .95, -1.02, 1.36),
                       (s * 1.0, .1, 1.25), (s * .5, .1, 1.4), (s * 1.02, -.6, 1.3), (s * .55, -.9, 1.75)], bev=.03, seg=1))
make("skull", merge(*parts), ("shark_dark", "mouth_dark"), parent="shark_body", mat_fn=skull_mat)
chain = []
for a, b in zip(EDGE[:-1], EDGE[1:]):
    chain.append(segment(Vector(a) + Vector((0, 0, 0)), Vector(b), .13, .16, bev=.03, seg=1, up=Vector((0, -1, 0)), ext=(.05, .05)))
make("lip_upper", merge(*chain), "lip_grey", parent="skull")
# ---- mâchoire inférieure : pièce séparée, cuvette grise, plancher rouge
JC, JRX, JRZ, JY, JAW = 1.30, .88, .8, -1.0, .34
def jarc(a, sc=1.0, dy=0.0, dz=0.0):
    t = math.radians(a)
    return (JRX * sc * math.cos(t), JY + dy - JAW * max(0, -math.sin(t)), JC + JRZ * sc * math.sin(t) + dz)
low_a = list(range(180, 361, 20))
jp = []
for a in low_a:
    jp += [jarc(a), jarc(a, 1.12, .1, -.12)]
jp += [(-.98, -.3, 1.3), (.98, -.3, 1.3), (-.75, -.3, .8), (.75, -.3, .8), (0, -.3, .6)]
def jaw_mat(p, c):
    return 1 if p.normal.z > .35 else 0
make("jaw_lower", hull(jp, bev=.03, seg=1), ("lip_grey", "mouth_dark"), parent="shark_body", mat_fn=jaw_mat)
lo = [segment(Vector(jarc(a)), Vector(jarc(b)), .12, .18, bev=.03, seg=1, up=Vector((0, -1, 0)), ext=(.04, .04)) for a, b in zip(low_a[:-1], low_a[1:])]
make("lip_lower", merge(*lo), "lip_grey", parent="jaw_lower")

# ---- dents : une dizaine de grosses dents crème
def tooth(base, tip, w):
    base, tip = Vector(base), Vector(tip); L = (tip - base).length
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=w, radius2=0, depth=L)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, 0, L / 2)), verts=bm.verts)
    return place(bm, base, frame(base, tip))
ups, los = [], []
for x, L in ((-.78, .2), (-.4, .3), (0, .34), (.4, .3), (.78, .2)):
    b = edge_pt(x) + Vector((0, .05, .02)); ups.append(tooth(b, b + Vector((0, .06, -L)), .1))
for a, L in ((200, .16), (228, .24), (256, .27), (284, .27), (312, .24), (340, .16)):
    b = Vector(jarc(a)) + Vector((0, .05, -.02)); los.append(tooth(b, b + Vector((0, .06, L)), .09))
make("teeth_upper", merge(*ups), "fang_cream", parent="skull", smooth=False)
make("teeth_lower", merge(*los), "fang_cream", parent="jaw_lower", smooth=False)

# ---- planète + anneau
PC = Vector((0, -.7, 1.45))
make("planet", sphere((.27, .27, .27), PC, seg=14, rings=10), "planet_purple", parent="jaw_lower")
ringbm = torus_y(.38, .014, 0, 0, 0, n=28, m=5)
bmesh.ops.transform(ringbm, matrix=eul(78, 0, 14), verts=ringbm.verts)
make("planet_ring", place(ringbm, PC), "ring_orange", parent="planet")

# ---- yeux (amandes enfoncées dans la joue) et sourcils
for s in (-1, 1):
    k = "R" if s > 0 else "L"
    ex = s * .93
    eye = hull([(ex, -.95, 1.66), (ex, -.7, 1.64), (ex, -.82, 1.72), (ex, -.82, 1.56), (ex + s * .035, -.82, 1.65), (ex - s * .04, -.82, 1.65)])
    make("eye_" + k, eye, "eye_yellow", parent="skull", smooth=False)
    make("pupil_" + k, sphere((.025, .035, .06), (ex + s * .03, -.84, 1.65), seg=8, rings=5), "pupil_dark", parent="eye_" + k)
    make("brow_" + k, hull([(s * .5, -1.2, 1.96), (s * 1.0, -.95, 1.85), (s * 1.0, -.55, 1.84), (s * .5, -.8, 2.04),
                             (s * .95, -.95, 1.74), (s * .6, -1.2, 1.8)], bev=.02, seg=1), "shark_dark", parent="skull")

# ---- nageoires
def fin(name, pts, mat, par="shark_body"):
    make(name, hull(pts, bev=.012, seg=1), mat, parent=par)
fin("dorsal_fin", [(-.06, .0, 1.95), (.06, .0, 1.95), (-.06, 1.1, 1.8), (.06, 1.1, 1.8), (-.02, 1.1, 3.0), (.02, 1.1, 3.0), (0, .3, 2.5)], "fin_pink")
fin("dorsal_fin_small", [(-.04, 1.45, 1.74), (.04, 1.45, 1.74), (-.04, 1.75, 1.72), (.04, 1.75, 1.72), (0, 1.9, 2.1)], "fin_pink")
fin("tail_fin_top", [(-.06, 1.6, 1.6), (.06, 1.6, 1.6), (-.06, 1.95, 1.58), (.06, 1.95, 1.58), (-.02, 2.5, 2.6), (.02, 2.5, 2.6), (0, 1.9, 1.9)], "fin_pink")
fin("tail_fin_bottom", [(-.06, 1.65, 1.38), (.06, 1.65, 1.38), (-.06, 1.95, 1.4), (.06, 1.95, 1.4), (0, 2.35, .85), (0, 1.9, .95)], "fin_pink")
for s, k in ((-1, "L"), (1, "R")):
    fin("pectoral_" + k, [(s * .7, -.2, 1.0), (s * .7, .6, .85), (s * .72, .55, 1.1), (s * .7, -.15, 1.22),
                          (s * 1.6, .95, .72), (s * 1.6, 1.25, .72), (s * 1.62, 1.1, .86), (s * 1.0, .5, .75)], "shark_mid")
    fin("pectoral_tip_" + k, [(s * 1.4, .85, .72), (s * 1.4, 1.15, .72), (s * 1.42, 1.0, .85), (s * 1.95, 1.3, .66), (s * 1.95, 1.5, .66), (s * 1.97, 1.4, .72)], "fin_pink", par="pectoral_" + k)
    # branchies : 3 fentes courbes dans le contour du flanc
    for i, y0 in enumerate((.0, .28, .56)):
        parts = []
        pts = [(y0 + .0, 1.62), (y0 + .09, 1.32), (y0 + .09, 1.02), (y0 + .0, .78)]
        P = []
        for (yy, zz) in pts:
            _, _, cz_, rx_, rz_, _ = st_at(yy)
            P.append(Vector((s * (rx_ * math.sqrt(max(.05, 1 - ((zz - cz_) / rz_) ** 2)) + .02), yy, zz)))
        for a_, b_ in zip(P[:-1], P[1:]):
            parts.append(segment(a_, b_, .07, .05, bev=.01, seg=1, up=Vector((s, 0, 0)), ext=(.03, .03)))
        make("gill_%s%d" % (k, i), merge(*parts), "gill_glow", parent="shark_body", smooth=False)

# ======================================================================= parentage
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    p = OBJ[par][0] if par else root
    ob.parent = p
    if par: ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
print("objets:", len(meshes), "triangles:", tris)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "requin_violet_planete.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.60, 0.72, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.6
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.30, 0.55, 0.85, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 30
chk.inputs["Color1"].default_value = (.16, .18, .26, 1); chk.inputs["Color2"].default_value = (.20, .22, .30, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.7; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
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
