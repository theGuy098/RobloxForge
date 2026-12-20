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

def mouth_gradient(mat):
    """Dégradé rose clair (près des lèvres) vers rouge sombre (fond de gorge), selon la distance à la caméra de la capture."""
    nt = mat.node_tree; b = nt.nodes["Principled BSDF"]
    cd = nt.nodes.new("ShaderNodeCameraData"); mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = 5.5; mr.inputs["From Max"].default_value = 6.9
    cr = nt.nodes.new("ShaderNodeValToRGB")
    cr.color_ramp.elements[0].position = .0; cr.color_ramp.elements[0].color = hex_rgba("#E58AAE")
    cr.color_ramp.elements[1].position = 1.0; cr.color_ramp.elements[1].color = hex_rgba("#701048")
    nt.links.new(cd.outputs["View Distance"], mr.inputs["Value"]); nt.links.new(mr.outputs["Result"], cr.inputs["Fac"])
    nt.links.new(cr.outputs["Color"], b.inputs["Base Color"])
mouth_gradient(M["mouth_dark"])
M["gum"] = bpy.data.materials.new("mat_gum"); M["gum"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#E7799E")
M["gum"].node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .6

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
CAP = dict(res=(640, 950), fov=40, dist=6.6, height=2.15, pitch=6.7, yaw=0.0, shift=(-0.055, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

# ======================================================================= POSE (racine) : le requin regarde vers -Y en local
POSE = dict(yaw=-58.0, pitch=-8.0, roll=-8.0, loc=(0, 0, 0))
BODY_SCALE = (1.0, .66, 1.0)
HEAD = dict(yaw=8.0, pitch=-10.0, roll=-6.0, pivot=(0, -.2, 1.4), scale=(.78, 1.0, .9))   # rotation de la tête, indépendante du corps
root = bpy.data.objects.new("shark_root", None); coll.objects.link(root)
root.rotation_euler = (math.radians(POSE["pitch"]), math.radians(POSE["roll"]), math.radians(POSE["yaw"]))
root.location = POSE["loc"]; root.scale = (.88, .88, .88)
bp = bpy.data.objects.new("body_pivot", None); coll.objects.link(bp); bp.location = (0, -.6, 1.3)
hp = bpy.data.objects.new("head_pivot", None); coll.objects.link(hp); hp.location = HEAD["pivot"]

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
    (2.00, 0, 1.52, .07, .10, 0),
    (1.75, 0, 1.48, .20, .28, 0),
    (1.40, 0, 1.40, .38, .46, 0),
    (1.00, 0, 1.32, .62, .64, 0),
    (.55, 0, 1.30, .86, .72, 0),
    (.10, 0, 1.36, 1.0, .72, 0),
    (-.35, 0, 1.40, 1.0, .70, 0),
    (-.60, 0, 1.42, .86, .62, 0),
]
def st_at(y):
    for a, b in zip(ST[:-1], ST[1:]):
        if b[0] <= y <= a[0]:
            t = (a[0] - y) / (a[0] - b[0]); return [a[i] + (b[i] - a[i]) * t for i in range(6)]
    return ST[-1]
bm, tags = loft(ST, N)
def body_mat(p, c):
    return 1 if p.normal.z < -.45 else 0
make("shark_body", bm, ("shark_dark", "shark_mid"), parent="body_pivot", mat_fn=body_mat)

# ---- crâne massif : 3 hulls facettés (centre + 2 joues), l'arche de la gueule reste ouverte
def skull_mat(p, c):
    return 1 if (p.normal.z < -.5 and c.y > -1.05) else 0
EDGE = [(-.95, -1.02, 1.36), (-.5, -1.22, 1.72), (0, -1.32, 1.80), (.5, -1.22, 1.72), (.95, -1.02, 1.36)]
def edge_pt(x):
    ax = abs(x); pts = EDGE[2:]
    for a, b in zip(pts[:-1], pts[1:]):
        if a[0] <= ax <= b[0]:
            t = (ax - a[0]) / (b[0] - a[0]); return Vector((x, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t))
    return Vector((x, pts[-1][1], pts[-1][2]))
top = [(-.55, -1.45, 2.08), (.55, -1.45, 2.08), (0, -1.6, 1.98), (-.9, -.7, 2.28), (.9, -.7, 2.28), (0, -.9, 2.34),
       (-1.0, -.1, 2.16), (1.0, -.1, 2.16), (0, 0, 2.4)]
cen = hull(top + [(-.5, -1.22, 1.72), (.5, -1.22, 1.72), (0, -1.32, 1.8), (-.5, .1, 1.4), (.5, .1, 1.4)], bev=.03, seg=1)
parts = [cen]
parts.append(hull([(-.6, -1.2, 2.1), (.6, -1.2, 2.1), (-.85, -.5, 2.25), (.85, -.5, 2.25), (0, -.35, 2.52), (-.45, -1.0, 2.38), (.45, -1.0, 2.38), (0, -1.5, 2.14), (-.5, .05, 2.38), (.5, .05, 2.38)], bev=.03, seg=1))
for s in (-1, 1):
    parts.append(hull([(s * 1.0, -.1, 2.25), (s * .9, -.7, 2.4), (s * .55, -1.45, 2.12), (s * .5, -1.22, 1.72), (s * .95, -1.02, 1.36),
                       (s * 1.0, .1, 1.25), (s * .5, .1, 1.4), (s * 1.02, -.6, 1.3), (s * .55, -.9, 1.75)], bev=.03, seg=1))
parts.append(hull([(-.62, -1.25, 1.72), (-1.0, -1.05, 1.7), (-1.02, -1.3, 1.88), (-.75, -1.5, 1.9), (-.95, -1.4, 1.72), (-.55, -1.5, 1.75), (-.85, -1.2, 1.95)], bev=.025, seg=1))
make("skull", merge(*parts), ("shark_dark", "mouth_dark"), parent="head_pivot", mat_fn=skull_mat)
chain = []
for a, b in zip(EDGE[:-1], EDGE[1:]):
    chain.append(segment(Vector(a) + Vector((0, 0, 0)), Vector(b), .24, .3, bev=.04, seg=1, up=Vector((0, -1, 0)), ext=(.06, .06)))
make("lip_upper", merge(*chain), "lip_grey", parent="skull")
# ---- mâchoire inférieure : pièce séparée, cuvette grise, plancher rouge
JC, JRX, JRZ, JY, JAW = 1.34, .82, .56, -1.0, .30
def jarc(a, sc=1.0, dy=0.0, dz=0.0):
    t = math.radians(a)
    return (JRX * sc * math.cos(t), JY + dy - JAW * max(0, -math.sin(t)), JC + JRZ * sc * math.sin(t) + dz)
low_a = list(range(180, 361, 20))
def lipw(a):   # la lèvre inférieure s'élargit vers le bas à droite (x>0)
    u = min(1.0, max(0.0, (a - 235) / 110.0)); return .13 + .2 * u * u * (3 - 2 * u)
def sweep_lip(angles, wfn, yfront=-.1, nsec=5):
    """Lèvre inférieure : tube de section variable balayé le long de l'arc de la mâchoire."""
    bm = bmesh.new(); rings = []
    for a in angles:
        t = math.radians(a); P = Vector(jarc(a)); r = Vector((math.cos(t), 0, math.sin(t)))
        w = wfn(a); back = .14 + w * .6
        sec = [(-.02, yfront), (w * .55, yfront - .03), (w, yfront + .05), (w * 1.05, back * .6), (w * .8, back), (0, back * .9)]
        rings.append([bm.verts.new(P + r * rho + Vector((0, yy, 0)) ) for rho, yy in sec])
    for i in range(len(rings) - 1):
        for k in range(len(rings[0])):
            j = (k + 1) % len(rings[0])
            bm.faces.new((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm
make("jaw_lower", sweep_lip(list(range(186, 375, 7)), lipw), "lip_grey", parent="head_pivot")
# gorge : entonnoir rouge qui donne de la profondeur à la gueule
THR = [(-.9, 0, 1.4, .8, .52, 0), (-.4, 0, 1.38, .72, .5, 0), (.1, 0, 1.36, .55, .4, 0), (.5, 0, 1.35, .3, .25, 0)]
tb, _ = loft(THR, 20)
bmesh.ops.reverse_faces(tb, faces=tb.faces[:])
make("throat", tb, "mouth_dark", parent="head_pivot")

# ---- dents : une dizaine de grosses dents crème
def tooth(base, tip, w):
    base, tip = Vector(base), Vector(tip); L = (tip - base).length
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=w, radius2=0, depth=L)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, 0, L / 2)), verts=bm.verts)
    return place(bm, base, frame(base, tip))
ups, los = [], []
for x, L in ((-.85, .16), (-.68, .24), (-.48, .3), (-.25, .26), (0, .34), (.25, .3), (.48, .3), (.68, .24), (.85, .18)):
    b = edge_pt(x) + Vector((0, .05, .02)); ups.append(tooth(b, b + Vector((0, .06, -L)), .085))
for a, L in ((198, .16), (214, .2), (230, .26), (246, .27), (262, .29), (278, .29), (294, .27), (310, .26), (326, .22), (342, .16)):
    b = Vector(jarc(a)) + Vector((0, .05, -.02)); los.append(tooth(b, b + Vector((0, .06, L)), .062))
gu = [segment(edge_pt(x0) + Vector((0, .07, -.04)), edge_pt(x1) + Vector((0, .07, -.04)), .1, .1, bev=.02, seg=1, ext=(.03, .03)) for x0, x1 in zip(( -.95, -.5, 0, .5), (-.5, 0, .5, .95))]
make("gum_upper", merge(*gu), "gum", parent="skull", smooth=False)
gl = [segment(Vector(jarc(a0)) + Vector((0, .07, .0)), Vector(jarc(a1)) + Vector((0, .07, .0)), .07, .07, bev=.015, seg=1, ext=(.02, .02)) for a0, a1 in zip(range(190, 350, 20), range(210, 370, 20))]
make("gum_lower", merge(*gl), "gum", parent="jaw_lower", smooth=False)
make("teeth_upper", merge(*ups), "fang_cream", parent="skull", smooth=False)
make("teeth_lower", merge(*los), "fang_cream", parent="jaw_lower", smooth=False)

# ---- planète + anneau
PC = Vector((.05, -.95, 1.18))
make("planet", sphere((.3, .3, .3), PC, seg=14, rings=10), "planet_purple", parent="jaw_lower")
_a, _b = PC + Vector((.3, -.62, -.1)), PC + Vector((.3, .55, .1)); _u = (_b - _a).normalized(); _m = (_a + _b) / 2
_s = Vector((0, 1, 0)).cross(_u).normalized(); _v = _u.cross(_s)
rod = hull([_a, _b + _u * .1] + [_a.lerp(_b, f) + _s * w + _v * w * s2 for f, w in ((.1, .03), (.55, .036), (.88, .02)) for s2 in (-1, 1)] +
           [_a.lerp(_b, f) - _s * w + _v * w * s2 for f, w in ((.1, .03), (.55, .036), (.88, .02)) for s2 in (-1, 1)])
make("planet_ring", rod, "ring_orange", parent="planet")

# ---- yeux (amandes sur la face avant-latérale de la joue) et sourcils
def rotz_pts(pts, c, ang):
    R = eul(0, 0, ang); return [tuple(Vector(c) + R @ (Vector(p) - Vector(c))) for p in pts]
EYE = dict(y=-.8, z=1.9, tilt=24, K=1.25)
M["iris_brown"] = bpy.data.materials.new("mat_iris"); M["iris_brown"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#6B3A12")
M["hilite"] = bpy.data.materials.new("mat_hilite"); _b = M["hilite"].node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = (1, 1, 1, 1); _b.inputs["Emission Color"].default_value = (1, 1, 1, 1); _b.inputs["Emission Strength"].default_value = 1.0
for s in (-1, 1):
    k = "R" if s > 0 else "L"
    hit, nrm, _, _ = BVH["skull"].ray_cast(Vector((s * 4.0, EYE["y"], EYE["z"])), Vector((-s, 0, 0)))
    n = Vector(nrm).normalized(); c = Vector(hit)
    a_ = Vector((0, math.cos(math.radians(EYE["tilt"])), math.sin(math.radians(EYE["tilt"]))))
    t = (a_ - n * a_.dot(n)).normalized(); bb = n.cross(t).normalized()
    K = EYE["K"]
    # cavité sombre (amande large) enfoncée, puis bourrelet facetté autour
    KS = K * 1.35
    sock = [c + t * (.30 * KS) + n * .0, c - t * (.30 * KS) + n * .0, c + bb * (.17 * KS) + n * .0, c - bb * (.15 * KS) + n * .0, c - n * .10 + t * .1, c - n * .10 - t * .1]
    make("socket_" + k, hull(sock), "pupil_dark", parent="skull", smooth=False)
    def almond(L, Wd, h, m=10, off=0.0):
        ps = []
        for i in range(m):
            u = 2 * math.pi * i / m
            ps.append(c + t * (L * math.cos(u)) + bb * (Wd * math.sin(u) * (1 - .25 * math.cos(u))) + n * (off))
        return ps + [c + n * (off + h)]
    make("eye_" + k, hull(almond(.27 * K, .17 * K, .07, 10, 0.03)), "eye_yellow", parent="skull", smooth=False)
    pc = c + n * .02
    def disc(r, h, off, m=10):
        return [pc + t * (r * math.cos(2 * math.pi * i / m)) + bb * (r * 1.15 * math.sin(2 * math.pi * i / m)) + n * off for i in range(m)] + [pc + n * (off + h)]
    make("iris_" + k, hull(disc(.12 * K, .035, .1)), "iris_brown", parent="eye_" + k, smooth=False)
    make("pupil_" + k, hull(disc(.065 * K, .03, .125)), "pupil_dark", parent="eye_" + k, smooth=False)
    make("glint_" + k, hull(disc(.022 * K, .01, .14)), "hilite", parent="eye_" + k, smooth=False)
    # arcade sourcilière facettée qui surplombe l'œil
    ar = [c + t * (.4 * K) + bb * (.3 * K) + n * .12, c - t * (.38 * K) + bb * (.22 * K) + n * .1,
          c + t * (.3 * K) + bb * (.13 * K) + n * .1, c - t * (.28 * K) + bb * (.1 * K) + n * .1,
          c + t * (.35 * K) + bb * (.3 * K) - n * .15, c - t * (.35 * K) + bb * (.25 * K) - n * .15, c + bb * (.38 * K) + n * .1]
    make("brow_" + k, hull(ar, bev=.015, seg=1), "shark_dark", parent="skull")

# ---- nageoires
def fin(name, pts, mat, par="shark_body"):
    make(name, hull(pts, bev=.012, seg=1), mat, parent=par, smooth=False)
fin("dorsal_fin", [(-.14, -.4, 2.0), (.14, -.4, 2.0), (-.14, 1.9, 1.75), (.14, 1.9, 1.75), (-.03, 1.7, 3.2), (.03, 1.7, 3.2), (0, .6, 2.7), (.09, 1.0, 2.75), (-.02, 1.25, 3.05), (.07, 1.5, 2.3), (-.1, .9, 2.5)], "fin_pink")
fin("dorsal_fin_small", [(-.04, 1.45, 1.74), (.04, 1.45, 1.74), (-.04, 1.75, 1.72), (.04, 1.75, 1.72), (0, 1.9, 2.1)], "fin_pink")
fin("tail_fin_top", [(-.06, 1.6, 1.6), (.06, 1.6, 1.6), (-.06, 1.95, 1.58), (.06, 1.95, 1.58), (-.02, 2.5, 2.6), (.02, 2.5, 2.6), (0, 1.9, 1.9)], "fin_pink")
fin("tail_fin_bottom", [(-.06, 1.65, 1.38), (.06, 1.65, 1.38), (-.06, 1.95, 1.4), (.06, 1.95, 1.4), (0, 2.35, .85), (0, 1.9, .95)], "fin_pink")
for s, k in ((-1, "L"), (1, "R")):
    PZ = .24
    fin("pectoral_" + k, [(s * .7, -.2, 1.0 + PZ), (s * .7, .6, .85 + PZ), (s * .72, .55, 1.1 + PZ), (s * .7, -.15, 1.22 + PZ),
                          (s * 1.6, .95, .72 + PZ), (s * 1.6, 1.25, .72 + PZ), (s * 1.62, 1.1, .86 + PZ), (s * 1.0, .5, .75 + PZ), (s * 1.2, .3, .84 + PZ)], "shark_mid")
    fin("pectoral_tip_" + k, [(s * 1.4, .85, .72 + PZ), (s * 1.4, 1.15, .72 + PZ), (s * 1.42, 1.0, .85 + PZ), (s * 1.95, 1.3, .66 + PZ), (s * 1.95, 1.5, .66 + PZ), (s * 1.97, 1.4, .72 + PZ)], "fin_pink", par="pectoral_" + k)
    # branchies : 3 fentes courbes effilées (croissants) dans le contour du flanc
    for i, y0 in enumerate((-.05, .33, .71)):
        parts = []
        key = [(y0 - .02, 1.74), (y0 + .07, 1.56), (y0 + .12, 1.40), (y0 + .1, 1.26), (y0 + .02, 1.10)]
        NS = 9; P = []; W = []
        for j in range(NS):
            u = j / (NS - 1); f = u * (len(key) - 1); i0 = min(int(f), len(key) - 2); fr = f - i0
            yy = key[i0][0] + (key[i0 + 1][0] - key[i0][0]) * fr; zz = key[i0][1] + (key[i0 + 1][1] - key[i0][1]) * fr
            _, _, cz_, rx_, rz_, _ = st_at(yy)
            P.append(Vector((s * (rx_ * math.sqrt(max(.05, 1 - ((zz - cz_) / rz_) ** 2)) + .02), yy, zz)))
            W.append(.03 + .15 * math.sin(math.pi * u) ** .8)
        for j, (a_, b_) in enumerate(zip(P[:-1], P[1:])):
            parts.append(segment(a_, b_, (W[j] + W[j + 1]) / 2, .08, bev=.01, seg=1, up=Vector((s, 0, 0)), ext=(.012, .012)))
        make("gill_%s%d" % (k, i), merge(*parts), "gill_glow", parent="shark_body", smooth=True)

# ======================================================================= parentage
bpy.context.view_layer.update()
hp.parent = root; bp.parent = root
for name, (ob, par) in OBJ.items():
    p = {"head_pivot": hp, "body_pivot": bp}.get(par) or (OBJ[par][0] if par else root)
    ob.parent = p
    if par: ob.matrix_parent_inverse = p.matrix_world.inverted()
bp.scale = BODY_SCALE
hp.scale = HEAD["scale"]
hp.rotation_euler = (math.radians(HEAD["pitch"]), math.radians(HEAD["roll"]), math.radians(HEAD["yaw"]))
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
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = int(os.environ.get("SAMP", 48))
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
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=900); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 450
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
