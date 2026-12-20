# Dragon 08 (lune et soleil, ailes orange) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 08_dragon_lune_orange.py -- <dossier_fiche> <dossier_sortie> [vues]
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
coll = bpy.data.collections.new("monster_08_dragon_lune_orange")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

EMIT = 1.0
M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .75
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = EMIT
    M[c["id"]] = m

# ======================================================================= caméra de la capture (créée d'abord : sert à déprojeter)
RES = (640, 950)
CAP = dict(fov=40, dist=6.3, height=2.07, pitch=7.0, yaw=10.0, shift=(0.0, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
scene.render.resolution_x, scene.render.resolution_y = RES
cam_data = bpy.data.cameras.new("cam_capture"); cam_data.sensor_fit = "VERTICAL"; cam_data.angle_y = math.radians(CAP["fov"])
cam_data.shift_x, cam_data.shift_y = CAP["shift"]
CAMO = bpy.data.objects.new("cam_capture", cam_data); scene.collection.objects.link(CAMO)
CAMO.location = CAP["loc"]; CAMO.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
bpy.context.view_layer.update()
_tr, _br, _bl, _tl = [Vector(v) for v in cam_data.view_frame(scene=scene)]

def ray_px(px, py):
    loc = _tl + (_tr - _tl) * (px / RES[0]) + (_bl - _tl) * (py / RES[1])
    return CAP["loc"], (CAMO.matrix_world.to_3x3() @ loc).normalized()

def U(px, py, y=0.0, plane=None):
    """Point 3D vu au pixel (px, py) de la capture, sur le plan y=const (ou plane=(point, normale))."""
    o, d = ray_px(px, py)
    if plane is None: plane = (Vector((0, y, 0)), Vector((0, 1, 0)))
    return intersect_line_plane(o, o + d * 20, Vector(plane[0]), Vector(plane[1]))

def MX(v):
    return Vector((-v.x, v.y, v.z))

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

def frame(a, b, up=Vector((0, 0, 1)), roll=0):
    z = (Vector(b) - Vector(a)).normalized()
    if abs(z.dot(up)) > .95: up = Vector((0, 1, 0))
    x = up.cross(z).normalized(); y = z.cross(x)
    return Matrix((x, y, z)).transposed() @ eul(0, 0, roll)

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

def ico(r, loc, sub=1, R=None):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    return place(bm, loc, R)

def ovoid(a, b, rw, rd, seg=10, rings=7, up=(0, 0, 1)):
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = sphere((rw, rd, L / 2), (0, 0, 0), seg=seg, rings=rings)
    return place(bm, (a + b) / 2, frame(a, b, Vector(up)))

def capsule(a, b, r1, r2, n=8):
    """Tube facetté arrondi de a (rayon r1) à b (rayon r2) : enveloppe convexe de deux sphères basse résolution."""
    pts = []
    for c, r in ((Vector(a), r1), (Vector(b), r2)):
        s = bmesh.new(); bmesh.ops.create_icosphere(s, subdivisions=1, radius=r)
        pts += [v.co + c for v in s.verts]; s.free()
    return hull(pts)

def tube(pts, radii, n=6, tip=False, flat=1.0):
    """Tube facetté le long d'une polyligne (rayons par point ; flat = aplatissement de la 2e direction)."""
    pts = [Vector(p) for p in pts]; bm = bmesh.new(); rings = []
    N = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if N is None:
            ref = Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((1, 0, 0))
            N = (ref - t * ref.dot(t)).normalized()
        else:
            N = (N - t * N.dot(t)).normalized()
        B = t.cross(N)
        r = radii[i]
        if tip and i == len(pts) - 1:
            rings.append([bm.verts.new(p)]); continue
        rings.append([bm.verts.new(p + r * math.cos(2 * math.pi * k / n) * N + r * flat * math.sin(2 * math.pi * k / n) * B) for k in range(n)])
    for A, Bv in zip(rings, rings[1:]):
        for k in range(n):
            if len(Bv) == 1: bm.faces.new((A[k], A[(k + 1) % n], Bv[0]))
            else: bm.faces.new((A[k], A[(k + 1) % n], Bv[(k + 1) % n], Bv[k]))
    bm.faces.new(rings[0][::-1])
    if len(rings[-1]) > 1: bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def lathe(profile, cx, cy, n=8, phase=0.0, sx=1.0, sy=1.0):
    """Solide de révolution facetté d'axe Z ; profile = [(r, z)] de bas en haut."""
    bm = bmesh.new(); rings = []
    for r, z in profile:
        if r < 1e-6: rings.append([bm.verts.new((cx, cy, z))]); continue
        rings.append([bm.verts.new((cx + sx * r * math.cos(phase + 2 * math.pi * k / n), cy + sy * r * math.sin(phase + 2 * math.pi * k / n), z)) for k in range(n)])
    for A, B in zip(rings, rings[1:]):
        for k in range(n):
            k2 = (k + 1) % n
            if len(A) == 1 and len(B) == 1: continue
            if len(A) == 1: bm.faces.new((A[0], B[k2], B[k]))
            elif len(B) == 1: bm.faces.new((A[k], A[k2], B[0]))
            else: bm.faces.new((A[k], A[k2], B[k2], B[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def annulus_y(r_in, r_out, y0, y1, x, z, n=24, bev=.0, seg=2):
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

def torus_y(R, r, x, y, z, n=16, m=6):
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

def ring_on(center, axis, r_in, r_out, thick, n=10, bev=.008):
    bm = annulus_y(r_in, r_out, -thick / 2, thick / 2, 0, 0, n=n, bev=bev, seg=1)
    ax = Vector(axis).normalized(); ref = Vector((0, 0, 1)) if abs(ax.z) < .9 else Vector((1, 0, 0))
    x = ref.cross(ax).normalized(); z = x.cross(ax)
    return place(bm, center, Matrix((x, ax, z)).transposed())

def slab(pts, nrm, th, bev=0.0):
    """Plaque d'épaisseur th selon nrm, de contour pts (polygone éventuellement concave)."""
    nrm = Vector(nrm).normalized(); bm = bmesh.new()
    F = [bm.verts.new(Vector(p) - nrm * th / 2) for p in pts]
    Bk = [bm.verts.new(Vector(p) + nrm * th / 2) for p in pts]
    bm.faces.new(F); bm.faces.new(Bk[::-1])
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((F[j], F[i], Bk[i], Bk[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bev: chamfer(bm, bev, 1)
    return bm

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def mirror_bm(bm):
    bmesh.ops.scale(bm, vec=Vector((-1, 1, 1)), verts=bm.verts)
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm

def copy_bm(bm):
    me = bpy.data.meshes.new("_c"); bm.to_mesh(me); out = bmesh.new(); out.from_mesh(me); bpy.data.meshes.remove(me)
    return out

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)

POST = None      # transformation appliquée aux pièces en cours (pose de la tête)

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None):
    if POST is not None: bmesh.ops.transform(bm, matrix=POST, verts=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    BVH[name] = BVHTree.FromBMesh(bm)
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

def make_pair(name, build, mats, parent=None, smooth=True, mat_fn=None):
    """build(side) -> bmesh côté +X (side=1) ; la copie -X est le miroir exact."""
    bm = build()
    left = mirror_bm(copy_bm(bm))
    pr = (lambda s: None) if parent is None else (lambda s: parent + s if parent + s in OBJ else parent)
    make(name + "_R", bm, mats, parent=pr("_R"), smooth=smooth, mat_fn=mat_fn)
    mf = (lambda p, c: mat_fn(p, Vector((-c.x, c.y, c.z)))) if mat_fn else None
    make(name + "_L", left, mats, parent=pr("_L"), smooth=smooth, mat_fn=mf)

def decal_px(name, target, poly_px, mat, parent=None, th=.012, lift=.004):
    """Décor plat : polygone en pixels de la capture, projeté depuis la caméra sur `target`."""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (px, py) in poly_px:
        o, d = ray_px(px, py)
        loc, nor, _, _ = tree.ray_cast(o, d)
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    bm = slab([p + n * (lift + th / 2) for p in pts], n, th)
    return bm

def strip_px(pts_px, w):
    """Polyligne en pixels -> polygone de largeur w pixels."""
    pts = [Vector((x, y)) for x, y in pts_px]; L, R = [], []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        nn = Vector((-t.y, t.x)) * (w / 2)
        L.append(p + nn); R.append(p - nn)
    return [tuple(v) for v in L + R[::-1]]

FD, FM, CR, OR, RO, GO, GM, INK = "fur_dark", "fur_mid", "cream", "orange", "red_orange", "gold", "gem_amber", "ink"

# ======================================================================= PATTES : tibia fin, anneau doré, collier crème, pied en cloche à gradins rayés
FX = .185         # écart des pieds (mesuré : pieds à 285 et 360 px)
def build_foot():
    prof = [(0, 0), (.10, 0), (.128, .025), (.142, .06), (.146, .072), (.153, .076), (.153, .097), (.146, .102), (.148, .115),
            (.154, .119), (.154, .14), (.145, .146), (.122, .2), (.096, .28), (.074, .35), (.062, .40), (0, .40)]
    return lathe(prof, FX, 0, n=8, phase=math.pi / 8, sy=.92)
def foot_mat(p, c):
    z = c.z
    if .073 < z < .1 or .116 < z < .143: return 1
    return 2 if z < .05 else 0
make_pair("foot", build_foot, (OR, GO, RO), mat_fn=foot_mat)
make_pair("foot_collar", lambda: lathe([(0, .395), (.082, .395), (.087, .43), (.08, .48), (0, .48)], FX, 0, n=10), CR, parent="foot")
make_pair("ankle_ring", lambda: torus_y(.05, .012, FX, -.03, .55, n=12, m=6), GO, parent="foot_collar")
make_pair("shin", lambda: capsule((FX, 0, .47), (FX - .01, .01, .67), .03, .036), OR, parent="foot_collar")

# ======================================================================= BASSIN, cuisses, ventre en losange
make("pelvis", ico((.22, .2, .17), (0, .04, .80), sub=2), FD)
make_pair("thigh", lambda: ico((.1, .11, .12), (.15, .01, .67), sub=1), FD, parent="pelvis")
make("belly_diamond", hull([(-.2, -.2, 1.0), (.2, -.2, 1.0), (0, -.2, .715),
                            (-.17, -.14, 1.0), (.17, -.14, 1.0), (0, -.15, .74)], bev=.008, seg=1), CR, parent="pelvis")

# ======================================================================= TORSE et cou
make("body_core", ico((.24, .21, .40), (0, .06, 1.25), sub=2), FD, parent="pelvis")
make("neck", capsule((0, -.02, 1.52), (0, -.12, 1.74), .065, .055), CR, parent="body_core")

# ======================================================================= QUATRE BRAS repliés devant le torse (deux étages)
def arm(side, zc, el_px, cuff_px, hand_px, k):
    """Bras : épaule -> coude arrondi (bord extérieur mesuré) -> avant-bras vers le centre, manchette crème, main."""
    s = side
    E = U(el_px[0] - s * 24, el_px[1], y=-.12)
    H = U(*hand_px, y=-.36)
    S = Vector((s * .2, .05, zc + .1))
    C0 = U(*cuff_px, y=-.3)
    t = max(.2, min(.9, (C0.x - E.x) / (H.x - E.x))); C = E.lerp(H, t)
    nm = ("R" if s > 0 else "L") + str(k)
    make("arm_upper_" + nm, capsule(S, E + Vector((0, .03, .04)), .082, .1), FD, parent="body_core")
    make("forearm_" + nm, capsule(E, H, .102, .085), FD, parent="arm_upper_" + nm)
    make("arm_cuff_" + nm, ring_on(C, (H - E).normalized(), .07, .104, .1, n=10), CR, parent="forearm_" + nm)
    H2 = H + Vector((-s * .05, -.04, -.09))
    make("hand_" + nm, capsule(H, H2, .078, .055), FD, parent="forearm_" + nm)
# étage haut (z ~ 1.27) puis étage bas (z ~ 1.05) ; pixels mesurés sur la capture
arm(-1, 1.27, (203, 476), (257, 486), (288, 482), 1)
arm(1, 1.27, (437, 470), (355, 481), (330, 482), 1)
arm(-1, 1.02, (212, 527), (263, 534), (294, 524), 2)
arm(1, 1.02, (431, 525), (360, 532), (336, 524), 2)

# barrettes crème d'épaule (racine des ailes, au-dessus des bras)
def build_shoulder_bar():
    a = U(366, 448, y=-.14); b = U(418, 420, y=.0)
    up = Vector((0, 0, 1)); d = (b - a).normalized(); side = d.cross(up).normalized()
    return hull([a + up * .05, a - up * .05, a + side * .05, a - side * .05, b + up * .03, b - up * .02, b + side * .03, b - side * .03, a.lerp(b, .5) + up * .07], bev=.01, seg=1)
make_pair("shoulder_claw", build_shoulder_bar, CR, parent="body_core")

# ======================================================================= GEMME (soleil) au centre du poitrail
GC = U(322, 442, y=-.45)
make("gem_core", hull([GC + Vector((0, 0, .115)), GC + Vector((-.085, 0, .0)), GC + Vector((.085, 0, .0)), GC + Vector((-.05, -.03, .07)),
                       GC + Vector((.05, -.03, .07)), GC + Vector((0, -.08, .02)), GC + Vector((0, .06, .02)), GC + Vector((0, 0, -.09))]), GM, parent="body_core", smooth=False)
def build_gem_petal():
    b = GC + Vector((.05, .0, -.04))
    return hull([b + Vector((0, -.04, .05)), b + Vector((0, .04, .04)), b + Vector((0, 0, -.05)), b + Vector((.1, -.01, -.05)), b + Vector((.07, -.03, .02))])
make_pair("gem_petal", build_gem_petal, RO, parent="gem_core")

# ======================================================================= TÊTE : crâne violet, sourcils crème en V, museau crème, joues orange, ailerons, crête, cornes
HC = Vector((0, -.06, 1.87))
# pose de la tête (capture) : tournée de 15° vers sa droite (-X) et décalée de 7 cm vers +X
POST = Matrix.Translation(HC + Vector((.07, 0, 0))) @ Matrix.Rotation(math.radians(-15), 4, 'Z') @ Matrix.Translation(-HC)
make("head", ico((.2, .18, .165), HC, sub=2), FD, parent="body_core")
make("face", hull([(-.18, -.16, 1.935), (.18, -.16, 1.935), (-.08, -.25, 1.915), (.08, -.25, 1.915), (0, -.275, 1.90),
                   (-.15, -.17, 1.85), (.15, -.17, 1.85), (-.07, -.26, 1.79), (.07, -.26, 1.79), (-.05, -.28, 1.73), (.05, -.28, 1.73),
                   (0, -.31, 1.68), (0, -.28, 1.645), (-.03, -.27, 1.655), (.03, -.27, 1.655),
                   (-.15, -.08, 1.9), (.15, -.08, 1.9), (0, -.12, 1.66)], bev=.008, seg=1), CR, parent="head")
def build_brow():
    pts = []
    for dy in (0, .05):
        pts += [(.01, -.285 + dy, 1.925), (.01, -.285 + dy, 1.885), (.185, -.175 + dy, 1.95), (.185, -.175 + dy, 1.915), (.1, -.25 + dy, 1.945), (.1, -.25 + dy, 1.9)]
    return hull(pts, bev=.006, seg=1)
make_pair("brow", build_brow, CR, parent="face")
make("forehead", hull([(0, -.24, 2.03), (-.035, -.24, 1.96), (.035, -.24, 1.96), (0, -.29, 1.92),
                       (0, -.16, 2.03), (0, -.16, 1.92)]), CR, parent="head")
def build_cheek():
    return hull([(.07, -.25, 1.82), (.13, -.22, 1.84), (.37, -.11, 1.80), (.33, -.12, 1.70), (.14, -.2, 1.70), (.2, -.1, 1.77), (.12, -.14, 1.82)], bev=.006, seg=1)
make_pair("cheek", build_cheek, OR, parent="head")
def build_fin():
    return hull([(.13, -.12, 1.83), (.13, -.12, 1.99), (.15, .02, 1.9), (.43, -.05, 1.985), (.38, -.07, 1.91), (.27, -.06, 1.84)], bev=.008, seg=1)
make_pair("crest_fin", build_fin, FD, parent="head")
make_pair("crest_fin_tip", lambda: hull([(.37, -.06, 1.96), (.385, -.07, 1.925), (.47, -.06, 2.02), (.38, -.04, 1.985)]), CR, parent="crest_fin")
make("crest_spike", hull([(-.055, -.14, 1.98), (.055, -.14, 1.98), (0, -.22, 1.98), (0, -.04, 1.98), (.01, -.13, 2.18)]), FD, parent="head")
make_pair("crest_side", lambda: hull([(.04, -.18, 1.97), (.13, -.18, 1.97), (.08, -.25, 1.95), (.08, -.08, 1.98), (.1, -.2, 2.1)]), FD, parent="head")
def build_horn():
    pts = [(.07, -.06, 1.985), (.15, -.05, 2.0), (.215, -.03, 2.045), (.235, -.01, 2.12), (.235, .0, 2.21), (.25, .01, 2.32)]
    return tube(pts, [.06, .078, .078, .066, .045, .0], n=6, tip=True)
make_pair("horn", build_horn, CR, parent="head")
POST = None

# ======================================================================= AILES (plan incliné vers l'arrière, membrane mince, os épais)
SWEEP = math.radians(32)
WN = Vector((math.sin(SWEEP), -math.cos(SWEEP), 0))      # normale avant de l'aile +X
WP = (Vector((.32, .14, 1.5)), WN)
def W(px, py):
    return U(px, py, plane=WP)
def wing_poly(pts, th, bev=0.0, off=0.0):
    return slab([W(*p) - WN * off for p in pts], WN, th, bev)

def wave(x0, y0, xp, yp, x1, y1, n=16):
    """Vague lisse : monte de (x0,y0) au sommet (xp,yp) puis redescend vers (x1,y1) (demi-cosinus)."""
    pts = []
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        if x <= xp: t = (x - x0) / (xp - x0); y = y0 + (yp - y0) * (1 - math.cos(math.pi * t)) / 2
        else: t = (x - xp) / (x1 - xp); y = yp + (y1 - yp) * (1 - math.cos(math.pi * t)) / 2
        pts.append((x, y))
    return pts
WB = wave(482, 464, 540, 429, 618, 470)          # bord bas de la membrane = haut du lobe rouge
def build_membrane():
    return wing_poly([(476, 258), (508, 278), (543, 304), (573, 335), (590, 363), (601, 405), (618, 470)] + WB[::-1][1:] + [(423, 437), (433, 405)], .035)
def build_lobe():
    return wing_poly([(618, 478), (590, 493), (556, 515), (527, 536), (505, 553), (497, 528), (492, 500), (478, 468)] + WB, .035)
def build_bone_lead():
    return wing_poly([(447, 219), (476, 221), (540, 254), (580, 284), (601, 316), (611, 360), (615, 405),
                      (599, 404), (588, 362), (571, 333), (541, 302), (506, 276), (480, 262)], .07, bev=.015)
def build_bone_inner():
    return wing_poly([(443, 236), (478, 254), (462, 320), (439, 408), (421, 401), (440, 320)], .055, bev=.012)
def build_claw():
    pts = [W(465, 234), W(440, 224), W(415, 214), W(386, 206)]
    return tube(pts, [.09, .078, .05, 0], n=6, tip=True, flat=.85)
def build_joint():
    return ico((.075, .07, .065), W(460, 236), sub=1)
make_pair("wing_frame", build_bone_lead, FM, parent="body_core")
make_pair("wing_bone_inner", build_bone_inner, FM, parent="wing_frame")
make_pair("wing_membrane", build_membrane, OR, parent="wing_frame", smooth=False)
make_pair("wing_lower", build_lobe, RO, parent="wing_membrane", smooth=False)
make_pair("wing_joint", build_joint, FM, parent="wing_frame")
make_pair("wing_claw", build_claw, CR, parent="wing_joint")

# décors de membrane (projetés depuis la caméra sur la membrane +X puis miroir)
def crescent_px(cx, cy, R, r, off, ang, n=18):
    """Croissant : disque R moins disque r décalé de off vers l'angle ang (côté de l'ouverture)."""
    a = (R * R - r * r + off * off) / (2 * off); h = math.sqrt(max(R * R - a * a, 1e-6))
    d_out = math.atan2(h, a); d_in = math.atan2(h, a - off)
    poly = []
    for i in range(n + 1):
        t = ang + d_out + (2 * math.pi - 2 * d_out) * i / n
        poly.append((cx + R * math.cos(t), cy + R * math.sin(t)))
    ox, oy = cx + off * math.cos(ang), cy + off * math.sin(ang)
    for i in range(1, n):
        t = ang + (2 * math.pi - d_in) - (2 * math.pi - 2 * d_in) * i / n
        poly.append((ox + r * math.cos(t), oy + r * math.sin(t)))
    return poly

def star_px(cx, cy, R, r):
    return [(cx + (R if i % 2 == 0 else r) * math.cos(math.pi / 2 * (i // 2) + (i % 2) * math.pi / 4 - math.pi / 2),
             cy + (R if i % 2 == 0 else r) * math.sin(math.pi / 2 * (i // 2) + (i % 2) * math.pi / 4 - math.pi / 2)) for i in range(8)]

def make_decal_pair(name, target, poly, mat, parent, th=.008):
    bm = decal_px(name, target + "_R", poly, mat, th=th)
    left = mirror_bm(copy_bm(bm))
    make(name + "_R", bm, mat, parent=parent + "_R", smooth=False)
    make(name + "_L", left, mat, parent=parent + "_L", smooth=False)

make_decal_pair("wing_crescent", "wing_membrane", crescent_px(560, 387, 27, 22, 10, math.radians(200)), CR, "wing_membrane")
make_decal_pair("wing_star", "wing_membrane", star_px(549, 386, 8, 2.5), CR, "wing_membrane")
S1 = wave(484, 459, 540, 424, 614, 465)
S2 = wave(494, 475, 545, 443, 614, 473)
make_decal_pair("wing_stripe", "wing_membrane", strip_px(S1, 5), CR, "wing_membrane")
make_decal_pair("wing_stripe_low", "wing_lower", strip_px(S2, 4), CR, "wing_lower")
def build_plaque():
    pts = [W(*q) + WN * .045 for q in ((470, 246), (482, 258), (470, 271), (458, 258))]
    return slab(pts, WN, .04, bev=.006)
make_pair("wing_plaque", build_plaque, GO, parent="wing_frame")

# ======================================================================= QUEUE (vers l'arrière gauche), anneaux crème, fil crème, ailerons et gemme
TP = [U(300, 598, y=.15), U(265, 592, y=.3), U(238, 585, y=.42), U(218, 578, y=.5)]
make("tail_seg1", tube(TP, [.1, .09, .075, .06], n=7), FM, parent="pelvis")
make("tail_band", merge(ring_on(TP[1].lerp(TP[2], .4), (TP[2] - TP[1]), .078, .097, .045, n=10),
                        ring_on(TP[2].lerp(TP[3], .7), (TP[3] - TP[2]), .058, .075, .04, n=10)), CR, parent="tail_seg1")
TQ = [TP[3], U(203, 571, y=.54), U(187, 568, y=.57), U(175, 574, y=.6), U(168, 587, y=.62)]
make("tail_seg2", tube(TQ, [.035, .028, .025, .023, .021], n=6), CR, parent="tail_seg1")
TT = U(163, 598, y=.62)
make("tail_fin", merge(hull([TT, TT + Vector((-.16, .0, -.07)), TT + Vector((-.05, .03, .06)), TT + Vector((-.06, -.03, -.03))]),
                       hull([TT, TT + Vector((.15, .0, -.13)), TT + Vector((.05, .03, .05)), TT + Vector((.07, -.03, -.06))])), RO, parent="tail_seg2")
G2 = U(162, 626, y=.62)
make("tail_tip", hull([G2 + Vector((0, 0, .12)), G2 + Vector((-.1, 0, .02)), G2 + Vector((.1, 0, .02)), G2 + Vector((0, -.08, .03)),
                       G2 + Vector((0, .08, .03)), G2 + Vector((-.05, -.05, .09)), G2 + Vector((.05, .05, .09)), G2 + Vector((0, 0, -.17))]), (GM, OR), parent="tail_fin", smooth=False,
     mat_fn=lambda p, c: 0 if c.z > G2.z + .03 else 1)

# ======================================================================= YEUX : fentes fermées encre (projetées sur le museau / sourcils)
for nm, poly in (("eye_L", strip_px([(294, 362), (300, 362), (307, 365), (315, 371)], 5)),
                 ("eye_R", strip_px([(349, 361), (344, 362), (336, 365), (329, 371)], 5))):
    make(nm, decal_px(nm, "face", poly, INK, th=.01, lift=.004), INK, parent="face", smooth=False)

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
if "capture" in only and len(only) > 1 or "blend" in only:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "dragon_lune_orange.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 40
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 0.93, 0.85, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.3
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.19, 0.48, 0.70, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=2000); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 1000
chk.inputs["Color1"].default_value = (.06, .072, .12, 1); chk.inputs["Color2"].default_value = (.072, .084, .135, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 3.6; sun.color = (1.0, .93, .85); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(38.7), math.radians(0), math.radians(118.6))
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
