# Golem 34 (livre rose) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 34_golem_livre_rose.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_34_golem_livre_rose")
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
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .25; b.inputs["Roughness"].default_value = .45   # métal atténué : l'or de la capture est jaune clair
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0   # 1.0 : couleur affichée = hex (vue Standard) ; spec : 2.0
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
SMOOTH_ANGLE = math.radians(22)   # biseaux lissés, grandes faces nettes (rendu « Roblox »)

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
# Cadrage déduit de reference.jpg (640x950) : FOV vertical 40°, horizon à y~70 px, caméra surélevée côté +X.
CAP = dict(res=(640, 950), fov=40, dist=3.4, height=2.2, pitch=17.0, yaw=25.0, shift=(0.0, 0.0), tx=0.0, ty=0.0)
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])) + CAP["tx"], -CAP["dist"] * math.cos(math.radians(CAP["yaw"])) + CAP["ty"], CAP["height"]))
CAP["rot"] = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"])))

def cap_dir_to(p):
    return (Vector(p) - CAP["loc"]).normalized()

def px_dir(px, py):
    """Direction monde du rayon passant par le pixel (px, py) de la capture."""
    W, H = CAP["res"]; f = (H / 2) / math.tan(math.radians(CAP["fov"]) / 2)
    cx = W / 2 + CAP["shift"][0] * H; cy = H / 2 - CAP["shift"][1] * H
    d = Vector(((px - cx) / f, -(py - cy) / f, -1.0))
    return (CAP["rot"].to_matrix() @ d).normalized()

def at_y(px, py, y):
    """Point monde du rayon-pixel sur le plan y = const."""
    d = px_dir(px, py); t = (y - CAP["loc"].y) / d.y
    return CAP["loc"] + d * t

def at_z(px, py, z):
    d = px_dir(px, py); t = (z - CAP["loc"].z) / d.z
    return CAP["loc"] + d * t

def proj(p):
    """Pixel (x, y) de la capture d'un point monde."""
    W, H = CAP["res"]; f = (H / 2) / math.tan(math.radians(CAP["fov"]) / 2)
    cx = W / 2 + CAP["shift"][0] * H; cy = H / 2 - CAP["shift"][1] * H
    v = CAP["rot"].to_matrix().inverted() @ (Vector(p) - CAP["loc"])
    return (cx + f * v.x / -v.z, cy - f * v.y / -v.z)

def ex(poly, y0, y1, bev=.012, seg=1, pinch=0.0, belly=0.0, mode="y"):
    """Prisme facetté déduit d'un polygone de pixels de la capture : face avant sur le plan y=y0, arrière sur y=y1.
    pinch : rétrécit la face arrière vers le centre ; belly : avance le centre de la face avant (volume bombé)."""
    fr = [at_y(px, py, y0) for px, py in poly]; bk = [at_y(px, py, y1) for px, py in poly]
    c = sum(fr, Vector()) / len(fr); cb = sum(bk, Vector()) / len(bk)
    bk = [cb + (p - cb) * (1 - pinch) for p in bk]
    pts = fr + bk
    if belly: pts.append(c + Vector((0, -belly, 0)))
    return hull(pts, bev, seg)

def vein(name, target, pts, mat, w=.024, parent=None, from_cam=True, direction=(0, 1, 0), taper_ends=False):
    """Veine/décor brisé : points 3D approchés, projetés sur `target` (depuis la caméra de capture par défaut)."""
    tree = BVH[target]; hits = []
    dense = []
    for a_, b_ in zip(pts, pts[1:]):
        a_, b_ = Vector(a_), Vector(b_)
        for t_ in range(4): dense.append(a_.lerp(b_, t_ / 4))
    dense.append(Vector(pts[-1]))
    for p in dense:
        p = Vector(p)
        if from_cam:
            d = cap_dir_to(p); o = CAP["loc"]
        else:
            d = Vector(direction).normalized(); o = p - d * 1.5
        loc, nor, _, _ = tree.ray_cast(o, d)
        if loc is None: print("veine hors cible", name, tuple(p)); continue
        hits.append((loc + nor * .007, nor))
    parts = []
    n_seg = len(hits) - 1  # (densifié : 4 sous-segments par segment)
    for k, ((a, na), (b, nb)) in enumerate(zip(hits, hits[1:])):
        n = (na + nb).normalized(); t = (b - a); L = t.length
        if L < 1e-4: continue
        t.normalize(); s = n.cross(t).normalized()
        R = Matrix((s, n, t)).transposed()
        ww = w
        tp = (1, 1)
        if taper_ends and k == n_seg - 1: tp = (.15, 1)
        bm = block((ww, .018, L + (w * .9 if not (taper_ends and k == n_seg - 1) else 0)), bev=0, taper=tp)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        if taper_ends and k == 0:
            for v in bm.verts:
                if v.co.z < 0: v.co.x *= .15
        parts.append(place(bm, a, R))
    if parts: make(name, merge(*parts), mat, parent=parent or target, smooth=False)

def decal(name, target, poly_xz, mat, parent=None, th=.012):
    """Décor plat (œil, marque) : polygone (x,z) projeté depuis la caméra sur `target`, extrudé selon la normale."""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (x, z) in poly_xz:
        p = Vector((x, -.2, z)); d = cap_dir_to(p)
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], d)
        if loc is None: print("décor hors cible", name, (x, z)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .003 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

# ======================================================================= MODÈLE
def Z(zx, zy):   # coordonnées de la capture zoomée x2 (recadrage 40,340) -> pixels de reference.jpg
    return (40 + zx / 2, 340 + zy / 2)
def PZ(*pts): return [Z(*p) for p in pts]
S, SS, LE = "stone_white", "stone_shade", "leather"
S0 = "stone_white"

# ---------- corps brun (masse centrale) + bassin
make("body_core", sphere((.42, .34, .38), at_y(330, 690, 0.0) + Vector((0, 0, 0))), (S0, LE), mat_fn=lambda p, c: 1 if (c.x < -.2 or (c.x > .05 and c.z > .45 and c.y > -.1)) else 0)
BODYC = at_y(330, 690, 0.0)

# ---------- tête : masse du visage (blanc), calotte (touffe), sourcil en V
face = PZ((185, 430), (260, 505), (480, 520), (700, 520), (800, 470), (745, 650), (730, 770), (520, 815), (330, 790), (250, 740), (195, 640))
make("head_core", ex(face, -.27, -.02, bev=.03, seg=2, pinch=.15, belly=.04), S, parent="body_core")
tuft = PZ((325, 115), (400, 57), (600, 57), (692, 125), (765, 190), (665, 255), (520, 290), (400, 275), (312, 225))
make("head_top", ex(tuft, -.17, .12, bev=.03, seg=2, pinch=.2, belly=.05), S, parent="head_core")
browL = PZ((90, 300), (195, 205), (230, 208), (430, 372), (440, 470), (395, 484), (300, 472), (190, 420), (110, 350))
browR = PZ((395, 380), (620, 258), (710, 262), (838, 330), (870, 392), (850, 458), (700, 445), (560, 440), (420, 484), (385, 470))
make("brow_l", ex(browL, -.36, -.12, bev=.015, seg=1, pinch=.1, belly=.015), S, parent="head_core")
make("brow_r", ex(browR, -.355, -.12, bev=.015, seg=1, pinch=.1, belly=.015), S, parent="head_core")
# cuir visible entre calotte et sourcil, et à gauche du visage
make("head_leather", ex(PZ((150, 330), (460, 380), (700, 330), (840, 420), (700, 470), (420, 480), (160, 440)), -.2, -.08, bev=.01), LE, parent="body_core")
make("face_leather_l", ex(PZ((130, 470), (200, 540), (215, 760), (150, 780), (115, 700)), -.24, -.1, bev=.01), LE, parent="body_core")

# ---------- yeux jaunes (émissifs), langue violette en trois dalles
eyeL = PZ((235, 455), (280, 462), (330, 495), (350, 520), (300, 522), (250, 500), (232, 475))
eyeR = PZ((430, 505), (470, 485), (540, 478), (600, 485), (610, 515), (570, 540), (490, 545), (440, 535))
make("eye_l", ex(eyeL, -.285, -.26, bev=0, belly=.01), "eye_yellow", parent="head_core", smooth=False)
make("eye_r", ex(eyeR, -.285, -.26, bev=0, belly=.01), "eye_yellow", parent="head_core", smooth=False)
make("tongue_l", ex(PZ((225, 575), (335, 575), (335, 690), (215, 682)), -.34, -.26, bev=.008), "tongue_violet", parent="head_core")
make("tongue", ex(PZ((335, 600), (468, 600), (468, 770), (485, 840), (395, 810), (335, 780)), -.36, -.27, bev=.008), "tongue_violet", parent="head_core")
make("tongue_r", ex(PZ((468, 640), (630, 640), (635, 755), (468, 765)), -.35, -.26, bev=.008), "tongue_violet", parent="head_core")

# ---------- bras droit du golem (côté gauche de l'image) et poing
make("fist_r", ex(PZ((30, 445), (85, 430), (150, 470), (158, 640), (108, 680), (28, 640), (20, 520)), -.2, .02, bev=.025, seg=2, pinch=.2, belly=.03), S, parent="body_core")
make("arm_strap_r", ex([(92,545),(135,552),(155,610),(165,690),(205,725),(190,762),(130,745),(104,695),(88,615)], -.2, -.0, bev=.015, seg=1, pinch=.1), LE, parent="body_core")

# ---------- bras gauche (côté droit de l'image) : bracelet cuir et gros poing à doigts roulés
make("arm_l", ex(PZ((940, 520), (1100, 590), (1110, 700), (1000, 830), (930, 760), (900, 600)), -.2, .06, bev=.03, seg=2, pinch=.2, belly=.04), S, parent="body_core")
ARC = [(385,640),(405,575),(450,528),(505,512),(552,535),(585,595),(592,670),(575,745),(540,762),(548,690),(540,620),(515,575),(480,566),(447,590),(430,645),(428,700)]
make("arm_strap_l", ex(ARC, -.14, .02, bev=.015, seg=1, pinch=.1, belly=.0), LE, parent="body_core")
fistL = PZ((768, 655), (850, 598), (950, 602), (985, 700), (990, 800), (905, 862), (815, 835), (775, 775))
make("fist_l", ex(fistL, -.3, -.08, bev=.03, seg=2, pinch=.15, belly=.04), S, parent="arm_l")
for i, (a, b) in enumerate((((775, 660), (975, 690)), ((775, 715), (985, 750)), ((790, 770), (960, 815)))):
    pass

# ---------- pieds, ventre
footL = PZ((290, 792), (335, 780), (440, 800), (600, 860), (612, 888), (560, 928), (420, 937), (312, 905), (285, 865))
footR = PZ((680, 925), (742, 905), (930, 890), (992, 930), (1012, 1050), (962, 1092), (800, 1106), (702, 1072), (675, 1000))
make("foot_l", ex(footL, -.20, .12, bev=.035, seg=2, pinch=.2, belly=.03), S, parent="body_core")
make("foot_r", ex(footR, -.25, .12, bev=.035, seg=2, pinch=.2, belly=.03), S, parent="body_core")
make("belly_plate", ex(PZ((500, 812), (700, 765), (900, 790), (965, 870), (830, 885), (610, 850)), -.24, -.0, bev=.03, seg=2, pinch=.2), S, parent="body_core")

# ---------- livre rose : couverture, pages, dos, sangle droite et fermoir dorés
BK = dict(pivot=Vector((-0.133, 0.157, 0.539)), tilt=-9.66, yaw=12.87, s=1.243)
def bk(bm):
    R = Matrix.Rotation(math.radians(BK["yaw"]), 4, "Z") @ Matrix.Rotation(math.radians(-BK["tilt"]), 4, "X")
    bmesh.ops.transform(bm, matrix=Matrix.Translation(BK["pivot"]) @ R @ Matrix.Scale(BK["s"], 4), verts=bm.verts)
    return bm
def cut_rect(x0, x1, z0, z1, y0, y1, c=.07, bev=.012):
    pts = []
    for (x, z) in ((x0 + c, z0), (x1 - c, z0), (x1, z0 + c), (x1, z1 - c), (x1 - c, z1), (x0 + c, z1), (x0, z1 - c), (x0, z0 + c)):
        pts += [(x, y0, z), (x, y1, z)]
    return hull(pts, bev, 1)
make("book_cover", bk(cut_rect(-.45, .46, 0, 1.18, 0, .10, c=.08, bev=.02)), "book_pink", parent="body_core")
def slab(poly_xz, y0, y1, bev=.012, seg=1):
    pts = []
    for (x, z) in poly_xz: pts += [(x, y0, z), (x, y1, z)]
    return hull(pts, bev, seg)
make("pages_block", merge(*[bk(slab(pl, .08, .31, .008)) for pl in (
    ((-.405, .02), (.52, .02), (.46, 1.12), (.40, 1.25), (-.405, 1.25)),
    ((-.39, .02), (.55, .02), (.48, 1.14), (.40, 1.30), (-.39, 1.30)),
    ((-.37, .02), (.58, .03), (.50, 1.11), (.395, 1.355), (-.37, 1.355)))]), "page_white", parent="book_cover")
make("book_back", bk(slab(((-.50, -.02), (.76, -.02), (.62, 1.0), (.53, 1.41), (.10, 1.43), (.07, 1.38), (-.18, 1.38), (-.2, 1.34), (-.5, 1.32)), .30, .40, .02)), "book_pink_dark", parent="book_cover")
make("book_rim_top", bk(hull([(-.45, -.035, 1.10), (.46, -.035, 1.10), (-.45, .13, 1.10), (.46, .13, 1.10), (-.45, -.035, 1.205), (.46, -.035, 1.205), (-.45, .13, 1.205), (.46, .13, 1.205)], .03, 2)), "book_pink", parent="book_cover")
G = "gold"
def goldline(p, q, w=.03):
    a, b = Vector(p), Vector(q); u = (b - a); L = u.length
    bm = block((w, .016, L + w), (0, 0, 0), bev=.003, seg=1)
    R = frame(a, b, Vector((0, -1, 0)))
    bmesh.ops.transform(bm, matrix=(Matrix.Translation((a + b) / 2) @ R.to_4x4()), verts=bm.verts)
    return bk(bm)
y_g = -.008
gl = [goldline((-.37, y_g, .98), (-.30, y_g, .55)), goldline((.355, y_g, .98), (.36, y_g, .52)), goldline((-.37, y_g, .98), (-.33, y_g, 1.02)),
      goldline((-.33, y_g, 1.02), (.0, y_g, 1.02)), goldline((.0, y_g, 1.02), (.30, y_g, 1.02)), goldline((.30, y_g, 1.02), (.355, y_g, .98))]
make("frame_gold", merge(*gl), G, parent="book_cover", smooth=False)
dm = []
DIA = ((-.03, .97), (.13, .83), (.07, .71), (-.09, .85))
for i in range(4):
    a, b = DIA[i], DIA[(i + 1) % 4]
    dm.append(goldline((a[0], y_g, a[1]), (b[0], y_g, b[1]), .026))
make("diamond_gold", merge(*dm), G, parent="book_cover", smooth=False)
# sangle droite du livre et fermoir doré (plaque + boulon)
make("clasp_plate", bk(slab(((.52, .44), (.76, .50), (.73, .93), (.52, .91)), .14, .42, .02)), G, parent="book_cover")
make("book_strap_r", merge(bk(slab(((.40, .30), (.52, .36), (.52, .86), (.64, .92), (.54, .95), (.40, .55)), .10, .40, .015)),
                           bk(slab(((.30, .40), (.55, .44), (.55, .54), (.30, .52)), -.02, .34, .015))), LE, parent="book_cover")
make("clasp_bolt", bk(hull([(.74, .20, .52), (.74, .36, .52), (.74, .20, .68), (.74, .36, .68), (.82, .23, .54), (.82, .33, .54), (.82, .23, .66), (.82, .33, .66)], .012, 1)), G, parent="clasp_plate")
# sangle en travers de la poitrine
make("strap_chest", ex([(398,478),(440,462),(500,438),(548,395),(572,388),(580,412),(556,458),(500,492),(440,508),(402,500)], -.16, -.02, bev=.015, seg=1, pinch=.1), LE, parent="body_core")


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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "golem_livre_rose.blend"))
# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 10 if os.environ.get("QUICK") else 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.86, 0.80, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.15
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.25, 0.52, 0.80, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=1500); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 750
chk.inputs["Color1"].default_value = (.085, .10, .15, 1); chk.inputs["Color2"].default_value = (.10, .115, .17, 1)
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
    co.location = CAP["loc"]; co.rotation_euler = CAP["rot"]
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
