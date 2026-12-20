# Fleur carnivore (monstre 12) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 12_fleur_carnivore.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_12_fleur_carnivore")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec + 2 teintes lues sur la capture)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

EXTRA = [dict(id="petal_tip", hex="#F08560", finish="matte"),      # extrémité orangée des pétales (capture)
         dict(id="mouth_dark", hex="#2B1226", finish="matte")]      # fond de gorge / pupille (capture)
M = {}
for c in spec["palette"] + EXTRA:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .45, "metal": .3, "emissive": .6}[c["finish"]]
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

def make(name, bm, mats, split=False, parent=None, smooth=True, mat_fn=None, ang=None):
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
        me.shade_smooth(); me.set_sharp_from_angle(angle=ang or SMOOTH_ANGLE)
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= caméra de la capture (reference.jpg 640x950)
CAP = dict(res=(640, 950), fov=40, dist=6.0, height=2.22, pitch=10.2, yaw=0.0, shift=(-0.021, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

# ======================================================================= BULBE : sphère facettée vert moyen / vert sombre dessous
BC = (0.0, 0.0, 0.43)
bulb = sphere((.31, .30, .22), BC, seg=12, rings=7)
make("bulb_base", bulb, ("leaf_mid", "leaf_dark"), mat_fn=lambda p, c: 1 if c.z < BC[2] - .04 else 0)

def spike(cx, cy, cz, r, h, lean=(0, 0), n=6):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n + .3
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a), cz))
        pts.append((cx + r * .88 * math.cos(a) + lean[0] * .4, cy + r * .88 * math.sin(a) + lean[1] * .4, cz + h * .5))
    pts.append((cx + lean[0], cy + lean[1], cz + h))
    return hull(pts, bev=.006, seg=1)

SP = [("spike_1", (-.14, -.02, .50), .115, .21, (-.02, 0)), ("spike_2", (.20, -.02, .45), .125, .22, (.02, 0)),
      ("spike_3", (0.0, -.15, .43), .11, .19, (0, -.02)), ("spike_4", (.16, .12, .58), .10, .19, (0, 0)),
      ("spike_5", (.37, .02, .46), .07, .13, (.02, 0)), ("spike_6", (-.07, .12, .60), .10, .17, (0, 0)),
      ("spike_7", (.30, .12, .58), .08, .15, (.01, 0))]
for nm, (x, y, z), r, h, ln in SP:
    make(nm, spike(x, y, z, r, h, ln), "lime", parent="bulb_base")
make("bulb_side_left", sphere((.19, .17, .15), (-.42, -.02, .52), seg=10, rings=7), "lime", parent="bulb_base")
make("bulb_side_right", sphere((.20, .18, .17), (.43, -.04, .44), seg=10, rings=7), "lime", parent="bulb_base")

# ======================================================================= RACINES-PATTES (marron) : cuisse épaisse, pied effilé, éperon de talon
def leg(tag, pts, w=.30, d=.26):
    prev = None
    for i, (a_, b_) in enumerate(zip(pts, pts[1:])):
        nm = "root_%s_%d" % (tag, i + 1)
        tp = (.85, .9) if i < len(pts) - 2 else (.4, .45)
        make(nm, segment(a_, b_, w * (1 - .1 * i), d * (1 - .1 * i), taper=tp, bev=.045, seg=2, ext=(.05, .03)), "root_brown", parent=prev or "bulb_base")
        prev = nm
    k = Vector(pts[-2])
    make("root_heel_" + tag, hull([(k.x - .08, k.y - .05, k.z), (k.x + .08, k.y - .05, k.z), (k.x - .08, k.y + .06, k.z), (k.x + .08, k.y + .06, k.z),
                                   (k.x, k.y, k.z - .20)], bev=.006, seg=1), "root_brown", parent="root_%s_2" % tag)

leg("left", [(-.15, .18, .42), (-.55, .20, .32), (-.80, .22, .20), (-.98, .22, .04)])
leg("right", [(.24, -.25, .40), (.50, -.38, .30), (.62, -.60, .15), (.78, -.85, .02)])
for tg, fx, fy, sx in (("left", -.93, .22, -1), ("right", .72, -.80, 1)):
    for k, (dx, dy) in enumerate(((.03 * sx, -.12), (.10 * sx, .05))):
        make("root_toe_%s_%d" % (tg, k + 1), segment((fx - .02 * sx, fy, .12), (fx + dx * 1.6, fy + dy * 1.6, .02), .13, .12, taper=(.3, .3), bev=.02, seg=1), "root_brown", parent="root_%s_3" % tg)
make("root_stub", segment((.10, .25, .24), (.14, .26, .08), .15, .14, taper=(.8, .8), bev=.03, seg=1), "root_brown", parent="bulb_base")

# ======================================================================= TIGE (courbe en S, cachée en partie par les pétales)
stem_pts = [(0.0, 0.0, .55), (.0, 0.0, .85), (.27, 0.0, 1.10), (.12, 0.0, 1.38)]
for i, (a, b) in enumerate(zip(stem_pts, stem_pts[1:])):
    make("stem_%d" % (i + 1), segment(a, b, (.34, .34, .32)[i], (.30, .30, .28)[i], bev=.05, seg=2, ext=(.05, .06)), "leaf_mid", parent="bulb_base" if i == 0 else "stem_%d" % i)

# ======================================================================= FLEUR : repère local (visage vers -Y), puis rotation (lacet -25°, roulis 11°)
FC = Vector((0.05, 0.0, 1.61))
FR = Matrix.Rotation(math.radians(-24), 3, 'Z') @ Matrix.Rotation(math.radians(11), 3, 'Y')
FM = Matrix.Translation(FC) @ FR.to_4x4()
def FLP(bm):
    bmesh.ops.transform(bm, matrix=FM, verts=bm.verts); return bm
FMH = FM @ Matrix.Rotation(math.radians(-14), 4, 'Z') @ Matrix.Rotation(math.radians(2), 4, 'Y')
def FL(bm):
    bmesh.ops.scale(bm, vec=Vector((1.0, 1.0, 1.0)), verts=bm.verts)
    bmesh.ops.transform(bm, matrix=FMH, verts=bm.verts); return bm

make("flower_core", FL(sphere((.50, .34, .40), (0, .05, .0), seg=14, rings=9)), "leaf_dark", parent="stem_3")

# ---- pétales : loft d'anneaux octogonaux, tranche rose / bande pêche en chevron / pointe orangée
def petal(name, phi, L, hw, T, dy=0.0, alpha=0.0, r0=.18):
    ph, al = math.radians(phi), math.radians(alpha)
    u = Vector((math.sin(ph) * math.cos(al), -math.sin(al), math.cos(ph) * math.cos(al))); v = Vector((math.cos(ph), 0, -math.sin(ph)))
    n = v.cross(u).normalized()
    FR_ = [0, .1, .2, .3, .4, .5, .58, .64, .73, .82, .91, 1.0]
    def wprof(f):
        return .45 + .55 * math.sin(f / .5 * math.pi / 2) if f < .5 else max(.015, math.cos((f - .5) / .5 * math.pi / 2) ** 1.6)
    bm = bmesh.new(); rings = []
    for i, f in enumerate(FR_):
        wf = wprof(f); r = r0 + (L - r0) * f; ring = []
        for k in range(10):
            a = k * 2 * math.pi / 10
            p = Vector((0, dy, 0)) + u * r + v * (hw * wf * math.cos(a)) + n * (T * wf * math.sin(a))
            if i in (7, 8): p -= u * (.10 * L * max(0, math.sin(a)) ** 1.0) 
            ring.append(bm.verts.new(p))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(10):
            f = bm.faces.new((rings[i][k], rings[i][(k + 1) % 10], rings[i + 1][(k + 1) % 10], rings[i + 1][k]))
            f.material_index = 0 if i < 7 else (1 if i == 7 else 2)
    bm.faces.new(rings[-1]); bm.faces.new(rings[0][::-1]).material_index = 0
    for f in bm.faces[-1:]: f.material_index = 2
    return FLP(bm)

PET = [("petal_top", 3, .82, .33, .15, .06, 0), ("petal_right", 68, 1.10, .35, .16, -.02, -6), ("petal_lower_right", 146, .92, .35, .16, -.02, -4),
       ("petal_lower_left", 224, 1.30, .35, .16, -.02, -4), ("petal_upper_left", 293, 1.02, .32, .15, .07, 0)]
for nm, phi, L, hw, T, dy, al in PET:
    make(nm, petal(nm, phi, L, hw, T, dy, al), ("petal_pink", "petal_peach", "petal_tip"), parent="flower_core", ang=math.radians(80))

# ---- visage
def hl(pts, bev=.008, seg=1): return FL(hull(pts, bev=bev, seg=seg))
make("lip_upper", hl([(-.66, -.40, -.02), (-.58, -.50, -.06), (.40, -.40, -.09), (.46, -.33, -.03), (-.56, -.32, .05), (.40, -.28, .08),
                      (-.50, -.10, .0), (.40, -.10, .0), (-.50, -.10, .07), (.40, -.10, .07)], bev=.012), "lime", parent="flower_core")
make("lip_upper_edge", hl([(-.50, -.40, -.02), (.40, -.40, -.02), (-.46, -.37, -.05), (.36, -.37, -.05), (-.50, -.33, .0), (.40, -.33, .0)], bev=.006), "leaf_mid", parent="lip_upper")
make("mouth_cavity", hl([(-.46, -.30, -.27), (.40, -.30, -.27), (-.46, -.30, -.02), (.40, -.30, -.02), (-.46, -.08, -.27), (.40, -.08, -.27), (-.46, -.08, -.02), (.40, -.08, -.02)], bev=.0), "mouth_dark", parent="flower_core")
make("tongue", hl([(-.40, -.30, -.27), (.34, -.30, -.27), (-.40, -.30, -.19), (.34, -.30, -.19), (-.40, -.12, -.28), (.34, -.12, -.28), (-.40, -.12, -.17), (.34, -.12, -.17)], bev=.01), "mouth_magenta", parent="mouth_cavity")
make("jaw_lower", hl([(-.50, -.40, -.27), (.38, -.40, -.27), (-.64, -.52, -.31), (.34, -.46, -.33), (-.46, -.10, -.27), (.38, -.10, -.27), (-.46, -.10, -.36), (.36, -.10, -.36), (-.40, -.34, -.38), (.28, -.34, -.38)], bev=.01), "lime", parent="flower_core")
make("chin_spike", hl([(-.44, -.44, -.32), (-.24, -.44, -.32), (-.44, -.28, -.36), (-.24, -.28, -.36), (-.42, -.52, -.52)], bev=.004), "lime", parent="jaw_lower")
make("brow", hl([(-.20, -.30, .27), (.30, -.28, .26), (-.20, -.34, .31), (.34, -.34, .32), (.56, -.20, .58), (.52, -.20, .46), (-.18, -.12, .27), (.30, -.10, .27), (-.18, -.12, .31), (.34, -.10, .31)], bev=.008), "lime", parent="flower_core")
make("horn_left", hl([(-.54, -.18, .20), (-.26, -.30, .22), (-.52, 0.0, .24), (-.26, -.04, .28), (-.60, -.10, .44)], bev=.006), "lime", parent="flower_core")
make("cheek_right", FL(sphere((.22, .26, .26), (.52, .0, -.02), seg=8, rings=5)), ("leaf_mid", "leaf_dark"), parent="flower_core",
     mat_fn=lambda p, c: 0 if p.normal.z > .35 else 1)
make("cheek_left", FL(sphere((.20, .26, .26), (-.50, .05, .0), seg=10, rings=7)), "leaf_mid", parent="flower_core")
make("eye_right", FL(sphere((.15, .04, .055), (.18, -.30, .17), seg=10, rings=6)), "eye_yellow", parent="flower_core")
make("pupil_right", FL(sphere((.028, .02, .035), (.15, -.335, .18), seg=8, rings=5)), "mouth_dark", parent="eye_right")
make("eye_left", FL(sphere((.06, .04, .04), (-.33, -.29, .17), seg=8, rings=6)), "eye_yellow", parent="flower_core")

def tooth(x, zb, L, w, tilt=0.0, yb=-.29):
    d = -1 if L < 0 else 1
    pts = [(x - w, yb - w * .4, zb), (x + w, yb - w * .4, zb), (x - w, yb + w * .6, zb), (x + w, yb + w * .6, zb), (x + tilt, yb - .02, zb + L)]
    return hull(pts, bev=.003, seg=1)
UP = [(-.44, .44, .075, .03), (-.19, .46, .08, -.02), (.03, .34, .07, .0), (.17, .25, .056, .0), (.28, .18, .05, .0)]
LO = [(-.33, .26, .06, .0), (-.17, .30, .055, -.05), (-.02, .23, .05, 0), (.11, .20, .045, 0), (.22, .16, .04, 0)]
make("teeth_upper", FL(merge(*[tooth(x, -.01, -L * 1.2, w * 1.3, t) for x, L, w, t in UP])), "tooth_cream", parent="lip_upper")
make("teeth_lower", FL(merge(*[tooth(x, -.27, L * 1.2, w * 1.3, t, yb=-.26) for x, L, w, t in LO])), "tooth_cream", parent="jaw_lower")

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "fleur_carnivore.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.80, 0.85, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.30, 0.55, 0.80, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 60
chk.inputs["Color1"].default_value = (.11, .13, .22, 1); chk.inputs["Color2"].default_value = (.13, .15, .25, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.6; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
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
