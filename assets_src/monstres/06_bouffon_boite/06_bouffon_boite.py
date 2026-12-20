# Bouffon dans sa boîte (fiche 06) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 06_bouffon_boite.py -- <dossier_fiche> <dossier_sortie> [vues]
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
coll = bpy.data.collections.new("monster_06_bouffon_boite")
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
    if c["finish"] == "metal":
        b.inputs["Metallic"].default_value = .5; b.inputs["Base Color"].default_value = hex_rgba("#F2C24A")  # or plus jaune (écart au hex du spec)
    else: b.inputs["Specular IOR Level"].default_value = .15
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0
    M[c["id"]] = m

# panneaux de caisse : mouth_red assombri (bordeaux presque noir de la capture)
_m = M["mouth_red"].copy(); _m.name = "mat_box_panel"
_m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#3A0A18")
M["box_panel"] = _m

# ======================================================================= caméra de la capture (ajustée sur les coins de la caisse)
CAP = dict(res=(640, 950), fov=40, loc=Vector((1.28, -4.56, 1.82)), pitch=9.93, yaw=17.75)
W_, H_ = CAP["res"]
F_ = (H_ / 2) / math.tan(math.radians(CAP["fov"] / 2))
R_CAM = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()

def _dir(u, v):
    return (R_CAM @ Vector(((u - W_ / 2) / F_, -(v - H_ / 2) / F_, -1.0))).normalized()

def PY(uv, y0):
    """Point 3D vu au pixel uv de la capture, sur le plan frontal y = y0."""
    o, d = CAP["loc"], _dir(*uv); t = (y0 - o.y) / d.y; return o + d * t

def px_m(px, p):
    return px * (Vector(p) - CAP["loc"]).dot(R_CAM @ Vector((0, 0, -1))) / F_

# ======================================================================= outils bmesh
def chamfer(bm, off, seg=2):
    if off > 0:
        bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=off, offset_type='OFFSET',
                        segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)

def place(bm, loc, R=None):
    mat = Matrix.Translation(Vector(loc)) @ (R.to_4x4() if R is not None else Matrix.Identity(4))
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts)
    return bm

def xform(bm, mat):
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts); return bm

def eul(rx=0, ry=0, rz=0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz))).to_matrix()

def block(size, loc=(0, 0, 0), R=None, bev=.01, seg=1, taper=(1, 1)):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        t = v.co.z + .5; sx = 1 + (taper[0] - 1) * t; sy = 1 + (taper[1] - 1) * t
        v.co = Vector((v.co.x * size[0] * sx, v.co.y * size[1] * sy, v.co.z * size[2]))
    chamfer(bm, bev, seg)
    return place(bm, loc, R)

def box_ab(a, b, bev=.008, seg=1):
    a, b = Vector(a), Vector(b)
    return block([abs(b[i] - a[i]) for i in range(3)], (a + b) / 2, bev=bev, seg=seg)

def hull(points, bev=0.0, seg=1):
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
    bmesh.ops.scale(bm, vec=Vector(r) if hasattr(r, "__len__") else Vector((r, r, r)), verts=bm.verts)
    return place(bm, loc)

def cyl_axis(a, b, r1, r2=None, n=10):
    a, b = Vector(a), Vector(b); r2 = r1 if r2 is None else r2
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=(b - a).length)
    z = (b - a).normalized(); up = Vector((0, 0, 1)) if abs(z.z) < .9 else Vector((1, 0, 0))
    x = up.cross(z).normalized(); y = z.cross(x)
    return place(bm, (a + b) / 2, Matrix((x, y, z)).transposed())

def tube(pts, radii, n=7, cap=True):
    """Tube facetté le long d'une polyligne (sections de rayon variable)."""
    pts = [Vector(p) for p in pts]; bm = bmesh.new(); rings = []
    prev_x = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        ref = Vector((0, 1, 0)) if prev_x is None else prev_x
        x = (ref - t * ref.dot(t)).normalized(); y = t.cross(x); prev_x = x
        rings.append([bm.verts.new(p + (x * math.cos(2 * math.pi * k / n) + y * math.sin(2 * math.pi * k / n)) * radii[i]) for k in range(n)])
    for A, B in zip(rings, rings[1:]):
        for k in range(n):
            j = (k + 1) % n; bm.faces.new((A[k], A[j], B[j], B[k]))
    if cap:
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def catmull(P, k=6):
    P = [Vector(p) for p in P]; out = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for s in range(k):
            t = s / k
            out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(P[-1]); return out

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

# ======================================================================= création d'objets
OBJ = {}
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

# ======================================================================= CAISSE (ouverte, couvercle relevé à l'arrière)
BW, BD, BH = 0.62, 0.45, 0.38      # largeur, profondeur, hauteur mesurées sur la capture
FR = 0.056                          # section des montants rouges
hx, hy = BW / 2, BD / 2
# panneaux sombres (fond + 4 parois), épaisseur 0.03, intérieur creux
pan = [box_ab((-hx + .01, -hy + .01, 0.0), (hx - .01, hy - .01, .04), bev=0),
       box_ab((-hx + .01, -hy + .01, 0.0), (hx - .01, -hy + .035, BH - .01), bev=0),
       box_ab((-hx + .01, hy - .035, 0.0), (hx - .01, hy - .01, BH - .01), bev=0),
       box_ab((-hx + .01, -hy + .01, 0.0), (-hx + .035, hy - .01, BH - .01), bev=0),
       box_ab((hx - .035, -hy + .01, 0.0), (hx - .01, hy - .01, BH - .01), bev=0)]
make("box_base", merge(*pan), "box_panel")
# montants rouges sur les 12 arêtes
bars = []
for sx in (-1, 1):
    for sy in (-1, 1):
        bars.append(box_ab((sx * hx - FR / 2 * (1 + sx), sy * hy - FR / 2 * (1 + sy), 0), (sx * hx + FR / 2 * (1 - sx), sy * hy + FR / 2 * (1 - sy), BH)))
for z0 in (0.0, BH - FR):
    for sy in (-1, 1):
        y0 = sy * hy - FR / 2 * (1 + sy)
        bars.append(box_ab((-hx, y0, z0), (hx, y0 + FR, z0 + FR)))
    for sx in (-1, 1):
        x0 = sx * hx - FR / 2 * (1 + sx)
        bars.append(box_ab((x0, -hy, z0), (x0 + FR, hy, z0 + FR)))
make("box_frame", merge(*bars), "box_red", parent="box_base")
# losanges crème jointifs sur la face avant
dw, dh = 0.165, 0.27
dia = []
for i in (-1, 0, 1):
    cx = i * dw; zc = BH / 2
    dia.append(hull([(cx - dw / 2, -hy - .004, zc), (cx + dw / 2, -hy - .004, zc), (cx, -hy - .004, zc - dh / 2), (cx, -hy - .004, zc + dh / 2),
                     (cx - dw / 2, -hy + .01, zc), (cx + dw / 2, -hy + .01, zc), (cx, -hy + .01, zc - dh / 2), (cx, -hy + .01, zc + dh / 2)]))
make("diamond_front", merge(*dia), "face_cream", parent="box_base", smooth=False)
# coins dorés (cubes chanfreinés + clou)
caps = []
CS = .08
for sx in (-1, 1):
    for sy in (-1, 1):
        for z in (CS / 2, BH - CS / 2 + .005):
            caps.append(block((CS, CS, CS), (sx * (hx - CS / 2 + .006), sy * (hy - CS / 2 + .006), z), bev=.01, seg=1))
            caps.append(sphere(.014, (sx * (hx - CS / 2 + .006), sy * (hy + .006) , z), seg=8, rings=4))
make("gold_corners", merge(*caps), "gold", parent="box_frame")
# couvercle relevé (charnière sur l'arête haute arrière), légèrement basculé vers l'arrière
LID_ANG = 124   # degrés d'ouverture
hinge = Vector((0, hy - .01, BH + .01))
RL = eul(-LID_ANG, 0, 0)
def lidp(x, y, z):   # coordonnées couvercle fermé (y vers l'avant depuis la charnière) -> monde
    return hinge + RL @ Vector((x, y, z))
lid_parts = [hull([lidp(sx * (hx - .01), y, z) for sx in (-1, 1) for y in (-.01, -BD + .01) for z in (.005, .03)])]
make("box_lid", lid_parts[0], "box_panel", parent="box_frame", smooth=False)
lbars = []
for (a, b) in [((-hx, 0, 0), (hx, -FR, FR)), ((-hx, -BD + FR, 0), (hx, -BD, FR)),
               ((-hx, 0, 0), (-hx + FR, -BD, FR)), ((hx - FR, 0, 0), (hx, -BD, FR))]:
    lbars.append(hull([lidp(x, y, z) for x in (a[0], b[0]) for y in (a[1], b[1]) for z in (a[2] - .004, b[2])], bev=.006))
make("box_lid_frame", merge(*lbars), "box_red", parent="box_lid")
lc = []
for sx in (-1, 1):
    for yy in (-BD + CS / 2 - .006, -CS / 2 + .006):
        c = lidp(sx * (hx - CS / 2 + .006), yy, CS / 2 - .01)
        lc.append(place(block((CS, CS, CS), bev=.01), c, RL))
make("box_lid_corners", merge(*lc), "gold", parent="box_lid_frame")
# tringle dorée à l'arrière de l'ouverture
make("gold_rod", cyl_axis(lidp(-hx + .04, -.045, -.01), lidp(hx - .04, -.045, -.01), .02, n=8), "gold", parent="box_frame")
# manivelle sur le flanc droit
make("crank_base", cyl_axis((hx, .0, BH * .52), (hx + .03, .0, BH * .52), .045, n=10), "gold", parent="box_frame")
make("crank_rod", cyl_axis((hx + .02, .0, BH * .52), (hx + .15, .0, BH * .52), .016, n=8), "gold", parent="crank_base")
make("crank_knob", merge(cyl_axis((hx + .13, .0, BH * .52), (hx + .2, .0, BH * .52), .034, .03, n=10)), "gold", parent="crank_rod")

# ======================================================================= TÊTE (repère local : face vers -Y, puis tournée)
HEAD_PX, HEAD_Y = (304, 334), -0.10
HC = PY(HEAD_PX, HEAD_Y)
HS = 1.0
HR = eul(0, 0, -30) @ eul(8, -20, 0)
HM = Matrix.Translation(HC) @ HR.to_4x4() @ Matrix.Scale(HS, 4)
def L(*p): return HM @ Vector(p)

skull = sphere((.21, .2, .22), (0, .1, .06), seg=10, rings=7)
make("head_core", xform(skull, HM), "face_cream", parent="spring")
mask_pts = [(-.26, -.22, .30), (.26, -.22, .30), (-.33, -.18, .08), (.33, -.18, .08), (-.29, -.25, -.08), (.29, -.25, -.08),
            (-.15, -.40, -.18), (.15, -.40, -.18), (-.04, -.56, -.27), (.04, -.56, -.27), (0, -.30, .08), (0, -.27, .24),
            (-.17, .06, .27), (.17, .06, .27), (-.19, .06, 0), (.19, .06, 0), (-.08, .0, -.22), (.08, .0, -.22)]
mask_local = hull(mask_pts)
MASK_BVH = BVHTree.FromBMesh(mask_local)
make("face_plate", xform(mask_local, HM), "face_cream", parent="head_core", smooth=False)

def conform(poly_xz, lift, sub=6):
    """Surface mince épousant le masque : polygone (x,z) local, subdivisé, projeté selon +Y local."""
    P = [Vector((x, z)) for x, z in poly_xz]; c = sum(P, Vector((0, 0))) / len(P)
    bm = bmesh.new(); cache = {}
    def V(q):
        key = (round(q.x, 5), round(q.y, 5))
        if key not in cache:
            loc, nor, _, _ = MASK_BVH.ray_cast(Vector((q.x, -1, q.y)), Vector((0, 1, 0)))
            if loc is None:
                print("décor hors cible", (q.x, q.y)); loc, nor = Vector((q.x, -.25, q.y)), Vector((0, -1, 0))
            cache[key] = bm.verts.new(loc + nor * lift)
        return cache[key]
    for a, b in zip(P, P[1:] + P[:1]):
        for r in range(sub):
            t0, t1 = r / sub, (r + 1) / sub
            for e in range(sub):
                s0, s1 = e / sub, (e + 1) / sub
                vs = list(dict.fromkeys([V(c.lerp(a.lerp(b, s0), t0)), V(c.lerp(a.lerp(b, s0), t1)),
                                         V(c.lerp(a.lerp(b, s1), t1)), V(c.lerp(a.lerp(b, s1), t0))]))
                if len(vs) >= 3:
                    try: bm.faces.new(vs)
                    except ValueError: pass
    return bm

def hdecal(name, poly_xz, mat, parent="face_plate", lift=.004):
    make(name, xform(conform(poly_xz, lift), HM), mat, parent=parent, smooth=False)

# bouche : contour noir, dents crème, ligne en dents de scie noire entre les deux rangées
upper = [(-.25, -.05), (-.12, -.08), (0, -.08), (.15, -.04), (.30, .04)]
lower = [(.27, -.01), (.15, -.13), (.03, -.25), (-.05, -.28), (-.14, -.2), (-.24, -.09)]
hdecal("mouth_grin", upper + lower, "ink_dark", lift=.004)
up_c = catmull(upper, 6); lo_c = catmull(lower[::-1], 6)
def inset(poly, k=.85):
    cx = sum(p[0] for p in poly) / len(poly); cz = sum(p[1] for p in poly) / len(poly)
    return [(cx + (x - cx) * k, cz + (z - cz) * k) for x, z in poly]
hdecal("teeth", inset([(p.x, p.y) for p in up_c] + [(p.x, p.y) for p in lo_c[::-1]], .9), "face_cream", parent="mouth_grin", lift=.008)
def lerp_line(line, u):
    f = u * (len(line) - 1); i0 = min(int(f), len(line) - 2); t = f - i0
    return line[i0].lerp(line[i0 + 1], t)
def strip(name, pts, w, mat, parent, lift=.012):
    """Trait noir épousant le masque : un quad par segment."""
    parts = []
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); n = Vector((-d.y, d.x)) * w / 2
        e = d * w / 2
        parts.append(conform([tuple(a - e + n), tuple(b + e + n), tuple(b + e - n), tuple(a - e - n)], lift, sub=3))
    make(name, xform(merge(*parts), HM), mat, parent=parent, smooth=False)
NZ = 9; zz = []
for k in range(NZ + 1):
    u = .06 + .88 * k / NZ
    a = lerp_line(up_c, u); b = lerp_line(lo_c, u)
    zz.append(a.lerp(b, .12) if k % 2 == 0 else a.lerp(b, .88))
strip("teeth_line", zz, .016, "ink_dark", "teeth")
# yeux : contour noir en amande + fente rose
for s, nm in ((1, "l"), (-1, "r")):
    blk = [(s * .01, -.04), (s * .15, -.015), (s * .32, .13), (s * .29, .20), (s * .14, .12), (s * .015, .04)]
    pink = [(s * .04, -.025), (s * .15, -.0), (s * .29, .13), (s * .15, .07), (s * .045, .01)]
    hdecal("eye_socket_" + nm, blk, "ink_dark", lift=.004)
    hdecal("eye_" + nm, pink, "eye_pink", parent="eye_socket_" + nm, lift=.008)
# losange doré du front (côté -X) et losange rouge de joue (côté +X)
hdecal("star_gold", [(-.13, .25), (-.095, .17), (-.13, .09), (-.165, .17)], "gold", lift=.006)
hdecal("cheek_diamond", [(.27, .07), (.295, .01), (.27, -.05), (.245, .01)], "hat_red", lift=.005)
# bonnet rouge : lobe arrondi derrière la tête, côté -X, qui retombe sur la gauche
cap_path = catmull([(-.02, .12, .16), (-.12, .12, .32), (-.27, .1, .39), (-.42, .05, .30), (-.50, .0, .10), (-.50, -.04, -.10)], 3)
cap_r = [ .26 - .23 * (i / (len(cap_path) - 1)) ** 1.1 for i in range(len(cap_path))]
cap = tube(cap_path, cap_r, n=7)
make("hat_cap", xform(cap, HM), "hat_red", parent="head_core")
# grelot latéral (côté -X, sous le bonnet)
make("ear_bell", xform(sphere(.035, (-.31, -.12, -.05), seg=8, rings=5), HM), "gold", parent="hat_cap")

# corne : tube facetté qui part du sommet, s'arque vers la droite puis s'enroule
horn_px = [(318, 275), (375, 243), (430, 230), (492, 233), (535, 252), (555, 282), (551, 312), (528, 327), (503, 326), (489, 311), (494, 297), (507, 292)]
horn_r = [46, 41, 36, 32, 26, 20, 16, 13, 10, 8, 6, 4]
horn_y = [0.0, 0.03, 0.06, 0.08, 0.1, 0.1, 0.1, 0.09, 0.08, 0.08, 0.08, 0.08]
hp = [PY(p, y) for p, y in zip(horn_px, horn_y)]
hr = [px_m(r, p) for r, p in zip(horn_r, hp)]
hp_s = catmull(hp, 4); hr_s = []
for i in range(len(hp) - 1):
    for s in range(4): hr_s.append(hr[i] + (hr[i + 1] - hr[i]) * s / 4)
hr_s.append(hr[-1] * .5)
make("horn_1", tube(hp_s, hr_s, n=7), "hat_dark", parent="hat_cap")
bell_c = PY((527, 372), 0.08); br = px_m(22, bell_c)
make("bell", sphere(br, bell_c, seg=9, rings=6), "gold", parent="horn_1")
make("bell_slot", cyl_axis(bell_c + Vector((0, -br * .9, -br * .1)), bell_c + Vector((0, -br * 1.02, -br * .1)), br * .25, n=6), "ink_dark", parent="bell")
make("bell_hook", cyl_axis(PY((524, 335), .08), bell_c, px_m(4, bell_c), n=6), "hat_dark", parent="horn_1")

# collerette : trois cônes plissés (crème, liseré sombre, pointes rouges)
NP = 12
def frill(r_top, z_top, r_pt, z_pt, r_notch, z_notch, phase=0.0, fold=.03):
    bm = bmesh.new(); top, mid, bot = [], [], []
    for i in range(2 * NP):
        a = 2 * math.pi * (i + phase) / (2 * NP)
        pt = (i % 2 == 0)
        rb, zb = (r_pt, z_pt) if pt else (r_notch, z_notch)
        rm = (r_top + rb) / 2 + (fold if pt else -fold); zm = (z_top + zb) / 2
        top.append(bm.verts.new((r_top * math.cos(a), r_top * math.sin(a), z_top)))
        mid.append(bm.verts.new((rm * math.cos(a), rm * math.sin(a), zm)))
        bot.append(bm.verts.new((rb * math.cos(a), rb * math.sin(a), zb)))
    n = 2 * NP
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((top[i], top[j], mid[j], mid[i])); bm.faces.new((mid[i], mid[j], bot[j], bot[i]))
    bm.faces.new(top)
    return bm
RUFF_M = Matrix.Translation(PY((282, 356), HEAD_Y)) @ (eul(0, 0, -30) @ eul(16, -14, 0)).to_4x4() @ Matrix.Translation((0, -.02, -.19))
make("collar_ruff", xform(frill(.19, 0.0, .51, -.30, .41, -.20), RUFF_M), "face_cream", parent="head_core", smooth=False)
make("collar_edge", xform(frill(.18, .0, .535, -.32, .43, -.22), RUFF_M @ Matrix.Translation((0, 0, -.006))), "ink_dark", parent="collar_ruff", smooth=False)
make("ruff_spike", xform(frill(.17, .0, .575, -.38, .44, -.25, phase=.0), RUFF_M @ Matrix.Translation((0, 0, -.014))), "box_red", parent="collar_ruff", smooth=False)

# ======================================================================= RESSORT : ruban doré en hélice, du fond de la caisse au dessous de la collerette
SP_BOT = Vector((-.01, .01, 0.12))
SP_TOP = RUFF_M @ Vector((0, 0, -.22))
TURNS, SR = 2.6, 0.215
ax = (SP_TOP - SP_BOT); axn = ax.normalized()
ux = Vector((1, 0, 0)); ux = (ux - axn * ux.dot(axn)).normalized(); uy = axn.cross(ux)
rb = bmesh.new(); rings = []; NS = 90
RW, RT = 0.06, 0.095      # largeur radiale, hauteur du ruban
for i in range(NS + 1):
    t = i / NS; a = math.radians(-120) + 2 * math.pi * TURNS * t
    c = SP_BOT + ax * t; rdir = ux * math.cos(a) + uy * math.sin(a)
    r = .165 + (SR - .165) * min(t / .3, 1) + .02 * t
    q = [c + rdir * (r - RW / 2) - axn * RT / 2, c + rdir * (r + RW / 2) - axn * RT / 2,
         c + rdir * (r + RW / 2) + axn * RT / 2, c + rdir * (r - RW / 2) + axn * RT / 2]
    rings.append([rb.verts.new(p) for p in q])
for A, B in zip(rings, rings[1:]):
    for k in range(4):
        j = (k + 1) % 4; rb.faces.new((A[k], A[j], B[j], B[k]))
rb.faces.new(rings[0][::-1]); rb.faces.new(rings[-1])
make("spring", rb, "gold", parent="box_base")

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "bouffon_boite.blend"))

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
wn["Background"].inputs[0].default_value = (0.80, 0.84, 0.95, 1)
wn["Background"].inputs[1].default_value = 1.0
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = hex_rgba("#86c0dc")
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=500); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = .21
tc = gmat.node_tree.nodes.new("ShaderNodeTexCoord"); gmat.node_tree.links.new(tc.outputs["Object"], chk.inputs["Vector"])
chk.inputs["Color1"].default_value = (.18, .20, .30, 1); chk.inputs["Color2"].default_value = (.12, .14, .22, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 4.0; sun.color = (1.0, .95, .9); sun.angle = math.radians(5)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(40), 0, math.radians(86))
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
