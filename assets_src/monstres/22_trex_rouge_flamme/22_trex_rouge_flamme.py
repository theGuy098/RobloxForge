# T-Rex rouge flamme (fiche 22) - modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 22_trex_rouge_flamme.py -- <dossier_fiche> <dossier_sortie> [vues]
#   vues : capture, face, profil, dessus, trois_quarts
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree
from bpy_extras.object_utils import world_to_camera_view

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_22_trex_rouge_flamme")
scene.collection.children.link(coll)

# ----------------------------------------------------------------------- matériaux
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
def add_mat(id_, hexc, finish, emis=1.0):
    m = bpy.data.materials.new("mat_" + id_)
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(hexc)
    if id_ in ("red_main", "red_dark"): col = (col[0] * .82, col[1] * .8, col[2] * .8, 1)   # rouge un peu plus sombre que la palette (rendu de la capture)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .4, "metal": .3, "emissive": .6}[finish]
    if finish == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emis
    if id_ in ("cream_claw",):
        b.inputs["Emission Color"].default_value = col; b.inputs["Emission Strength"].default_value = .2
    M[id_] = m
for c in spec["palette"]:
    add_mat(c["id"], "#F5C882" if c["id"] == "gold_glow" else c["hex"], c["finish"])  # éclats : teinte crème-or de la capture
add_mat("tongue", "#D8465E", "matte")      # langue/palais clair de la capture (absent de la palette)
add_mat("eye_pupil", "#10201E", "matte")

# ----------------------------------------------------------------------- outils bmesh (coordonnées monde)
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

def segment(a, b, w, d, taper=(1, 1), bev=.03, seg=2, up=Vector((0, 0, 1)), roll=0, ext=(0, 0), bottom=(1, 1)):
    a, b = Vector(a), Vector(b); u = (b - a).normalized()
    a2, b2 = a - u * ext[0], b + u * ext[1]
    L = (b2 - a2).length
    bm = block((w, d, L), (0, 0, L / 2), bev=bev, seg=seg, taper=taper, bottom=bottom)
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

def sphere(r, loc, seg=12, rings=8, R=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    return place(bm, loc, R)

def ovoid(a, b, rw, rd, seg=10, rings=6, roll_axis=None):
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = sphere((rw, rd, L / 2), (0, 0, 0), seg=seg, rings=rings)
    up = Vector((0, 0, 1)) if roll_axis is None else Vector(roll_axis)
    return place(bm, (a + b) / 2, frame(a, b, up))

def cone(base, tip, r, n=5, bev=0.0, up=Vector((0, 0, 1))):
    """Cône (griffe/dent) de base `base` (rayon r) à pointe `tip`."""
    base, tip = Vector(base), Vector(tip); L = (tip - base).length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=0.0, depth=L)
    bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
    chamfer(bm, bev, 1)
    return place(bm, base, frame(base, tip, up))

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

# ----------------------------------------------------------------------- pose : le monstre est modélisé face à -Y puis pivoté
BODY_YAW = 0.0
BODY = Matrix.Rotation(math.radians(BODY_YAW), 4, 'Z')

OBJ = {}
SMOOTH_ANGLE = math.radians(34)

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None, world=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if not world:
        bmesh.ops.transform(bm, matrix=BODY, verts=bm.verts)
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

# ----------------------------------------------------------------------- caméra de la capture
CAP = dict(res=(640, 950), fov=40, dist=5.2, height=2.05, pitch=10.4, yaw=0.0, shift=(-0.072, -0.045))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
cam_cap = bpy.data.cameras.new("cam_capture"); cam_cap.sensor_fit = "VERTICAL"; cam_cap.angle_y = math.radians(CAP["fov"])
cam_cap.shift_x, cam_cap.shift_y = CAP["shift"]
cam_cap_ob = bpy.data.objects.new("cam_capture", cam_cap); scene.collection.objects.link(cam_cap_ob)
cam_cap_ob.location = CAP["loc"]; cam_cap_ob.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
scene.render.resolution_x, scene.render.resolution_y = CAP["res"]
bpy.context.view_layer.update()
CW, CH = CAP["res"]

def px_to_world(px, py, depth):
    """Point 3D situé à `depth` m devant la caméra de capture, qui se projette au pixel (px, py)."""
    fwd = cam_cap_ob.matrix_world.to_3x3() @ Vector((0, 0, -1))
    rt = cam_cap_ob.matrix_world.to_3x3() @ Vector((1, 0, 0)); up = cam_cap_ob.matrix_world.to_3x3() @ Vector((0, 1, 0))
    c0 = CAP["loc"] + fwd * depth
    def proj(p):
        v = world_to_camera_view(scene, cam_cap_ob, p); return Vector((v.x * CW, (1 - v.y) * CH))
    p0 = proj(c0); px1 = proj(c0 + rt) - p0; py1 = proj(c0 + up) - p0
    A = Matrix(((px1.x, py1.x), (px1.y, py1.y))); sol = A.inverted() @ (Vector((px, py)) - p0)
    return c0 + rt * sol.x + up * sol.y, rt, up, fwd

# ======================================================================= CORPS (coordonnées monde, posées au pixel sur la capture)
RM, RD, GOLD, CL = "red_main", "red_dark", "gold_yellow", "cream_claw"
CAMP = cam_cap_ob.matrix_world.translation.copy()
def ray_dir(px, py):
    p, rt, up, fwd = px_to_world(px, py, 5.0)
    return (p - CAMP).normalized()
def Q(px, py, d):
    return px_to_world(px, py, d)[0]
def G(px, py, z=0.0):
    r = ray_dir(px, py); t = (z - CAMP.z) / r.z
    return CAMP + r * t
def GZ(px, py, z):
    return G(px, py, 0.0) + Vector((0, 0, z))
def depth_of(p):
    fwd = cam_cap_ob.matrix_world.to_3x3() @ Vector((0, 0, -1)); return (p - CAMP).dot(fwd)
def mpp(d): return d / ((CH / 2) / math.tan(math.radians(CAP["fov"] / 2)))

# ---- corps central
dC = 5.45
make("torso", sphere((.30, .30, .42), Q(338, 572, 5.6), seg=10, rings=7), RM)
make("throat", hull([Q(300, 508, 5.0), Q(374, 508, 5.0), Q(296, 520, 5.35), Q(378, 520, 5.35),
                     Q(306, 612, 5.0), Q(368, 612, 5.0), Q(304, 615, 5.35), Q(370, 615, 5.35),
                     Q(332, 540, 4.88)], bev=.02, seg=1), GOLD, parent="torso")
make("belly_plate", hull([Q(372, 505, 5.25), Q(440, 520, 5.45), Q(372, 585, 5.2), Q(430, 580, 5.45),
                          Q(380, 505, 5.55), Q(440, 525, 5.6), Q(380, 585, 5.55), Q(430, 580, 5.6)], bev=.02, seg=1),
     "cream_belly", parent="torso")

# ---- queue : plaques empilées sur le flanc droit, se recourbant vers la tête
tail_px = [(443, 538), (447, 505), (445, 470), (439, 436), (429, 408), (414, 390)]
tail_w = [.33, .32, .30, .27, .24, .19]
tail_pts = [Q(x, y, 5.55) for x, y in tail_px]
tsegs = []
for i in range(len(tail_pts) - 1):
    tsegs.append(segment(tail_pts[i], tail_pts[i + 1], tail_w[i], tail_w[i] * .95, taper=(tail_w[i + 1] / tail_w[i],) * 2, bev=.05, seg=1,
                         up=Vector((1, 0, 0)), ext=(.05, .07), roll=7 * i))
make("tail", merge(*tsegs), RM, parent="torso")
for i in range(len(tail_pts) - 1):
    a_, b_ = tail_pts[i], tail_pts[i + 1]; u = (b_ - a_).normalized()
    make("tail_ridge_%d" % (i + 1), ovoid(a_ - u * .02, a_ + u * .03, tail_w[i] * .6, tail_w[i] * .58, seg=8, rings=3), RD, parent="tail")

# ---- pattes arrière
LEG = {"L": dict(thigh=(258, 622), tr=(58, 44), shin=(278, 668), toes=[(207, 265, 317)], tip=[(190, 757), (250, 763), (310, 760)], toe_py=724, heel_py=694, fx=(208, 334)),
       "R": dict(thigh=(460, 612), tr=(56, 48), shin=(470, 670), toes=[(403, 450, 503)], tip=[(387, 767), (433, 783), (498, 793)], toe_py=745, heel_py=706, fx=(412, 527))}
for k, L in LEG.items():
    x0, x1 = L["fx"]; dF = depth_of(G((x0 + x1) / 2, L["heel_py"]))
    km = mpp(dF)
    foot = hull([G(x0 + 8, L["heel_py"], 0), G(x1 - 8, L["heel_py"], 0), G(x0, L["toe_py"] - 6, 0), G(x1, L["toe_py"] - 6, 0),
                 GZ(x0 + 12, L["heel_py"] - 6, .17), GZ(x1 - 12, L["heel_py"] - 6, .17), GZ(x0 + 6, L["toe_py"] - 12, .15), GZ(x1 - 4, L["toe_py"] - 12, .15)], bev=.03, seg=1)
    make("hind_foot_" + k, foot, RM, parent="torso")
    toes, claws = [], []
    for cx, (tx, ty) in zip(L["toes"][0], L["tip"]):
        hw = .105; tp = L["toe_py"]
        pf = G(cx, tp - 2, 0); pb = G(cx, tp - 32, 0); tf = GZ(cx, tp - 12, .15); tb = GZ(cx, tp - 36, .21)
        toes.append(hull([pf + Vector((-hw, 0, 0)), pf + Vector((hw, 0, 0)), pb + Vector((-hw * 1.1, 0, 0)), pb + Vector((hw * 1.1, 0, 0)),
                          tf + Vector((-hw, 0, 0)), tf + Vector((hw, 0, 0)), tb + Vector((-hw * 1.1, 0, 0)), tb + Vector((hw * 1.1, 0, 0))], bev=.03, seg=1))
        base = GZ(cx, tp + 8, .12); tip = GZ(tx, ty - 6, .0)
        claws.append(cone(base - Vector((0,0,.03)), tip, .105, n=6, bev=.006))
    make("toes_" + k, merge(*toes), RM, parent="hind_foot_" + k)
    make("claws_foot_" + k, merge(*claws), CL, parent="toes_" + k)
    tx_, ty_ = L["thigh"]; dT = dF - .1
    make("shin_" + k, block((.46, .32, .17), Q(L["shin"][0], L["shin"][1], dF - .05), bev=.04, seg=1, taper=(1.1, 1.05)), RD, parent="hind_foot_" + k)
    make("ankle_" + k, block((.44, .32, .10), Q(L["shin"][0], L["shin"][1] + 26, dF - .08), bev=.04, seg=1), RM, parent="shin_" + k)
    make("hind_leg_" + k, sphere((L["tr"][0] * mpp(dT), .30, L["tr"][1] * mpp(dT)), Q(tx_, ty_, dT), seg=8, rings=5), RM, parent="torso")

# ---- petits bras
ARM = {"L": dict(sh=(282, 552), wr=(247, 592), cl=[(232, 590), (253, 594)], d=5.0),
       "R": dict(sh=(382, 548), wr=(388, 600), cl=[(368, 607), (390, 611)], d=4.95)}
for k, A in ARM.items():
    d = A["d"]; sh = Q(*A["sh"], d); wr = Q(*A["wr"], d - .06); el = (sh + wr) / 2 + Vector((0, -.06, -.02))
    make("shoulder_" + k, sphere((.12, .12, .11), sh, seg=8, rings=5), RM, parent="torso")
    make("arm_" + k, merge(ovoid(sh, el, .10, .10), ovoid(el, wr, .085, .085)), RM, parent="shoulder_" + k)
    make("hand_" + k, block((.20, .15, .10), wr + Vector((0, -.03, .03)), bev=.03, seg=1), RM, parent="arm_" + k)
    cl = [cone(Q(cx, cy - 10, d - .22), Q(cx, cy + 30, d - .2), .045, n=6, bev=.003) for cx, cy in A["cl"]]
    make("claws_hand_" + k, merge(*cl), CL, parent="hand_" + k)

# ======================================================================= TÊTE
HEAD_PIVOT = Q(348, 404, 5.25); HEAD_PITCH = -1.0; HEAD_YAW = -28.0; HEAD_SCALE = .74
HM = Matrix.Translation(HEAD_PIVOT) @ Matrix.Rotation(math.radians(HEAD_YAW), 4, 'Z') @ Matrix.Rotation(math.radians(HEAD_PITCH), 4, 'X') @ Matrix.Scale(HEAD_SCALE, 4)
def hp(p): return HM @ Vector(p)
def hpts(pts): return [hp(p) for p in pts]

upper = hull(hpts([(-.37, 0, -.08), (.37, 0, -.08), (-.34, .02, .34), (.34, .02, .34),
                   (-.41, -.34, -.02), (.41, -.34, -.02), (-.40, -.34, .34), (.40, -.34, .34),
                   (-.28, -.86, .00), (.28, -.86, .00), (-.26, -.86, .17), (.26, -.86, .17),
                   (-.12, -.92, .32), (.12, -.92, .32), (-.12, -.92, .04), (.12, -.92, .04)]), bev=.02, seg=1)
make("skull", upper, RM)
# brows: blocs au-dessus des yeux
for s, k in ((-1, "R"), (1, "L")):
    br = hull(hpts([(s * .02, -.02, .26), (s * .42, -.02, .24), (s * .02, -.55, .28), (s * .43, -.50, .24),
                    (s * .04, -.02, .42), (s * .36, -.04, .40), (s * .06, -.50, .40), (s * .36, -.46, .37),
                    (s * .43, -.30, .16), (s * .40, -.12, .16)]), bev=.025, seg=1)
    make("brow_" + k, br, RD, parent="skull")
    # eyes
    if s < 0: continue   # oeil lointain masqué par le crâne
    ec = (s * .405, -.40, .21)
    ecy, ecz = -.54, .19
    ring_ = [(s * .45, ecy + .15 * math.cos(t), ecz + .105 * math.sin(t)) for t in [i_ * math.pi / 4 for i_ in range(8)]]
    eye = hull(hpts(ring_ + [(s * .50, ecy, ecz)]), bev=0, seg=1)
    make("eye_" + k, eye, "eye_teal", parent="skull", smooth=False)
    pup = hull(hpts([(s * .50, -.56, .16), (s * .50, -.60, .20), (s * .50, -.56, .25), (s * .48, -.56, .20)]))
    make("pupil_" + k, pup, "eye_pupil", parent="eye_" + k, smooth=False)
# rebord dur sous le crâne (palais sombre)
make("palate", hull(hpts([(-.33, -.02, .03), (.33, -.02, .03), (-.35, -.34, .03), (.35, -.34, .03),
                         (-.22, -.84, .07), (.22, -.84, .07), (-.30, -.02, -.02), (.30, -.02, -.02),
                         (-.30, -.34, -.02), (.30, -.34, -.02), (-.2, -.82, .0), (.2, -.82, .0)]), bev=0), "mouth_dark", parent="skull", smooth=False)
# dents du haut
teeth = []
for (x, y, L, r) in [(-.36, -.10, .11, .05), (-.38, -.30, .12, .055), (-.33, -.52, .13, .055), (-.24, -.76, .17, .07),
                     (-.07, -.86, .17, .065), (.07, -.86, .17, .065), (.24, -.76, .17, .07),
                     (.33, -.52, .13, .055), (.38, -.30, .12, .055), (.36, -.10, .11, .05)]:
    teeth.append(cone(hp((x, y, .04)), hp((x, y, .04)) + (HM.to_3x3() @ Vector((0, 0, -L * 1.05))), r * 1.0, n=4, bev=0))
make("teeth_upper", merge(*teeth), CL, parent="skull")

# mâchoire inférieure : pivot au fond de la gueule, ouverte de JAW_OPEN degrés
JAW_OPEN = 37.0
JM = HM @ Matrix.Translation(Vector((0, -.02, .0))) @ Matrix.Rotation(math.radians(JAW_OPEN), 4, 'X')
def jp(p): return JM @ Vector(p)
def jpts(pts): return [jp(p) for p in pts]
jaw = hull(jpts([(-.36, 0, -.02), (.36, 0, -.02), (-.30, 0, -.32), (.30, 0, -.32),
                 (-.38, -.34, -.02), (.38, -.34, -.02), (-.32, -.34, -.30), (.32, -.34, -.30),
                 (-.26, -.78, -.02), (.26, -.78, -.02), (-.22, -.80, -.24), (.22, -.80, -.24),
                 (-.10, -.86, -.04), (.10, -.86, -.04), (-.08, -.86, -.12), (.08, -.86, -.12)]), bev=.008, seg=1)
make("jaw_lower", jaw, GOLD, parent="skull")
rim = []
for s in (-1, 1):
    rim.append(hull(jpts([(s * .41, -.02, -.03), (s * .31, -.02, -.03), (s * .31, -.02, .07), (s * .41, -.02, .06),
                          (s * .42, -.34, -.03), (s * .31, -.34, -.03), (s * .31, -.34, .07), (s * .42, -.34, .06),
                          (s * .28, -.80, -.03), (s * .19, -.78, -.03), (s * .19, -.78, .07), (s * .28, -.80, .06)]), bev=.012, seg=1))
rim.append(hull(jpts([(-.28, -.78, -.03), (.28, -.78, -.03), (-.28, -.78, .07), (.28, -.78, .07),
                      (-.12, -.90, -.03), (.12, -.90, -.03), (-.12, -.90, .06), (.12, -.90, .06)]), bev=.012, seg=1))
make("jaw_rim", merge(*rim), GOLD, parent="jaw_lower")
make("mouth_floor", hull(jpts([(-.33, -.03, -.03), (.33, -.03, -.03), (-.34, -.34, -.03), (.34, -.34, -.03), (-.22, -.78, -.03), (.22, -.78, -.03),
                         (-.31, -.04, .045), (.31, -.04, .045), (-.32, -.34, .045), (.32, -.34, .045), (-.20, -.76, .045), (.20, -.76, .045)]), bev=.005, seg=1), "mouth_dark", parent="jaw_lower", smooth=False)
make("tongue", hull(jpts([(-.20, -.08, .03), (.20, -.08, .03), (-.21, -.40, .03), (.21, -.40, .03), (-.12, -.66, .03), (.12, -.66, .03),
                         (-.18, -.10, .09), (.18, -.10, .09), (-.19, -.40, .09), (.19, -.40, .09), (-.10, -.64, .08), (.10, -.64, .08),
                         (0, -.20, .13)]), bev=.01, seg=1), "tongue", parent="jaw_lower")
lt = []
for (x, y, L, r) in [(-.33, -.18, .10, .045), (-.27, -.46, .12, .05), (-.15, -.70, .13, .055), (.15, -.70, .13, .055), (.27, -.46, .12, .05), (.33, -.18, .10, .045)]:
    lt.append(cone(jp((x, y, .07)), jp((x, y, .07)) + (JM.to_3x3() @ Vector((0, 0, L))), r, n=4))
make("teeth_lower", merge(*lt), CL, parent="jaw_lower")

# ======================================================================= HALO : 8 éclats dorés (la capture en montre 8), orientés radialement dans le plan écran
HALO = [(205, 385), (218, 325), (252, 277), (300, 245), (413, 243), (460, 273), (491, 318), (505, 373)]
HC = (356, 395)
HD = CAP["dist"] - .2
for i, (px, py) in enumerate(HALO):
    p, rt, up, fwd = px_to_world(px, py, HD)
    ang = math.atan2(-(py - HC[1]), px - HC[0])          # direction radiale sur l'écran (y écran vers le bas)
    rad = (rt * math.cos(ang) + up * math.sin(ang)); tan = (-rt * math.sin(ang) + up * math.cos(ang))
    k = HD / ((CH / 2) / math.tan(math.radians(CAP["fov"] / 2)))   # m par pixel à cette profondeur
    Lr, Wo, Wi, Th = 24 * k, 20 * k, 12 * k, 9 * k
    pts = []
    for sgn in (-1, 1):
        pts += [p + rad * Lr / 2 + tan * sgn * Wo / 2 + fwd * Th / 2, p + rad * Lr / 2 + tan * sgn * Wo / 2 - fwd * Th / 2,
                p - rad * Lr / 2 + tan * sgn * Wi / 2 + fwd * Th / 2, p - rad * Lr / 2 + tan * sgn * Wi / 2 - fwd * Th / 2]
    make("halo_%d" % (i + 1), hull(pts, bev=.006, seg=1), "gold_glow", world=True, smooth=False)

# ======================================================================= parentage
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
body = [o for o in meshes if not o.name.startswith("halo")]
zmin = min((o.matrix_world @ v.co).z for o in body for v in o.data.vertices)
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "trex_rouge_flamme.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in body for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = int(os.environ.get('SAMPLES', 48))
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.68, 0.85, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = .65
wn = world.node_tree.nodes; wl = world.node_tree.links
# ciel : dégradé vertical bleu -> bleu pâle à l'horizon (vu seulement par la caméra)
tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Window"], sep.inputs[0]); wl.new(sep.outputs["Y"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = .70; ramp.color_ramp.elements[0].color = (.34, .56, .72, 1)
ramp.color_ramp.elements[1].position = .97; ramp.color_ramp.elements[1].color = (.20, .50, .78, 1)
sky = wn.new("ShaderNodeBackground"); wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 20
chk.inputs["Color1"].default_value = (.13, .145, .21, 1); chk.inputs["Color2"].default_value = (.16, .175, .25, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.7; sun.color = (1.0, .95, .88); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(48), math.radians(0), math.radians(-55))
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

def shoot(name, cam_ob, res, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = transparent
    ground.is_shadow_catcher = transparent
    scene.camera = cam_ob; scene.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)

if "capture" in only:
    shoot("capture_alpha", cam_cap_ob, CAP["res"], transparent=True)
    shoot("capture", cam_cap_ob, CAP["res"])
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
