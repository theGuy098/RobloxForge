# Ptéro jaune/blanc (fiche 38) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 38_ptero_jaune_blanc.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix, Euler

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_38_ptero_jaune_blanc")
scene.collection.children.link(coll)

# ----------------------------------------------------------------------- matériaux
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)
M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .45, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0
    M[c["id"]] = m

# ----------------------------------------------------------------------- outils bmesh (coordonnées monde)
def eul(rx=0, ry=0, rz=0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz))).to_matrix().to_4x4()

def T(*v): return Matrix.Translation(Vector(v))

def about(pivot, R):
    """Rotation R (Matrix 4x4) autour du point pivot."""
    return T(*pivot) @ R @ T(*(-Vector(pivot)))

def chamfer(bm, off, seg=1):
    if off > 0:
        bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=off, offset_type='OFFSET',
                        segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)

def ico(r, loc, sub=2, R=None):
    """Icosphère facettée déformée (rayons r = (rx,ry,rz))."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    for v in bm.verts: v.co = Vector((v.co.x * r[0], v.co.y * r[1], v.co.z * r[2]))
    if R is not None: bmesh.ops.transform(bm, matrix=R, verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(loc), verts=bm.verts)
    return bm

def hull(points, bev=0.0, seg=1):
    bm = bmesh.new()
    for p in points: bm.verts.new(Vector(p))
    res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    junk = [g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)]
    junk = list(set(junk))
    if junk: bmesh.ops.delete(bm, geom=junk, context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(2), verts=bm.verts[:], edges=bm.edges[:])
    chamfer(bm, bev, seg)
    return bm

def seg3(a, b, r0, r1, n=6, cap=True):
    """Tronc de cône (os, patte) de a à b, rayons r0 -> r1."""
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r0, radius2=r1, depth=L)
    z = (b - a).normalized(); up = Vector((0, 0, 1)) if abs(z.z) < .95 else Vector((0, 1, 0))
    x = up.cross(z).normalized(); y = z.cross(x)
    R = Matrix((x, y, z)).transposed().to_4x4()
    bmesh.ops.transform(bm, matrix=R, verts=bm.verts)
    bmesh.ops.translate(bm, vec=(a + b) / 2, verts=bm.verts)
    return bm

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def mirx(bm):
    """Copie miroir x -> -x (normales recalculées plus tard)."""
    c = bm.copy()
    for v in c.verts: v.co.x = -v.co.x
    bmesh.ops.reverse_faces(c, faces=c.faces)
    return c

# ----------------------------------------------------------------------- création d'objets
OBJ = {}
SMOOTH_ANGLE = math.radians(40)

def make(name, bm, mat, xf=None, parent=None, smooth=True):
    if xf is not None: bmesh.ops.transform(bm, matrix=xf, verts=bm.verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    center = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-center, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    me.materials.append(M[mat])
    if smooth:
        me.shade_smooth(); me.set_sharp_from_angle(angle=SMOOTH_ANGLE)
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= POSE (matrices de groupes)
# Modèle construit en repère créature (regarde vers -Y, ailes le long de X), puis chaque groupe est
# posé comme sur la capture : corps cabré face caméra, tête tournée à gauche, ailes asymétriques.
P = dict(
    body=dict(yaw=-15, pitch=-62, roll=-22, pos=(0.72, 0.0, 0.08)),
    head=dict(dir=(-0.97, 0.02, -0.22), roll=-55),
    wingR=dict(dir=(0.84, 0.2, 0.72), roll=-75, sc=1.0, off=(0, 0, 0)),       # +X : aile lointaine, longue, vers le haut-droite
    wingL=dict(dir=(-0.95, 0.10, 0.22), roll=40, sc=0.8, off=(0.3, 0.15, 0.55)),        # -X : aile proche, raccourcie (part vers l'arrière)
)
if os.environ.get("PJSON"):   # surcharge de pose pour les essais
    for k_, v_ in json.loads(os.environ["PJSON"]).items(): P[k_].update(v_)
BP = Vector((0, .1, 1.7))              # pivot du corps
BODY = T(*P["body"]["pos"]) @ about(BP, eul(0, P["body"]["roll"], 0) @ eul(0, 0, P["body"]["yaw"]) @ eul(P["body"]["pitch"], 0, 0))
def aim(pivot, local_dir, world_dir, roll=0, off=(0, 0, 0)):
    """Pose un groupe pour que `local_dir` (repère corps) pointe vers `world_dir` (repère monde), autour de `pivot`."""
    d0 = (BODY.to_3x3() @ Vector(local_dir)).normalized(); wd = Vector(world_dir).normalized()
    pw = BODY @ Vector(pivot)
    R = d0.rotation_difference(wd).to_matrix().to_4x4()
    Rr = Matrix.Rotation(math.radians(roll), 4, wd)
    return T(*off) @ T(*pw) @ Rr @ R @ T(*(-pw)) @ BODY
NP = Vector((0, -.55, 1.78))
HEAD = aim(NP, (0, -1, 0), P["head"]["dir"], P["head"]["roll"])
SHR = Vector((.25, -.2, 1.78)); SHL = Vector((-.25, -.2, 1.78))
WR = aim(SHR, (1, 0, 0), P["wingR"]["dir"], P["wingR"]["roll"], P["wingR"]["off"])
WL = aim(SHL, (-1, 0, 0), P["wingL"]["dir"], P["wingL"]["roll"], P["wingL"]["off"])

WHITE, BELLY, YW, YC, SPOT = "white_body", "cream_belly", "yellow_wing", "yellow_crest", "white_spot"
BEAK, FEET, EYE, PUP, GLOW = "beak_teal", "feet_teal", "eye_amber", "pupil_dark", "spark_glow"

# ----------------------------------------------------------------------- corps
make("body_core", ico((.36, .4, .33), (0, .1, 1.7), 2), WHITE, BODY)
make("belly", ico((.26, .3, .2), (0, .0, 1.58), 2), BELLY, BODY, parent="body_core")
make("rump", ico((.24, .22, .22), (0, .42, 1.68), 2), WHITE, BODY, parent="body_core")
# éventail de queue : triangle jaune plat pointant vers +Y
make("tail_fin", hull([(-.05, .5, 1.66), (.05, .5, 1.66), (-.13, .7, 1.62), (.13, .7, 1.62), (0, .68, 1.7),
                       (-.04, .5, 1.7), (.04, .5, 1.7), (0, .74, 1.64)], bev=.0), YC, BODY, parent="rump")

# ----------------------------------------------------------------------- cou, tête, bec
make("neck", hull([(-.2, -.3, 1.62), (.2, -.3, 1.62), (-.17, -.3, 1.98), (.17, -.3, 1.98),
                   (-.17, -.72, 1.74), (.17, -.72, 1.74), (-.17, -.72, 2.0), (.17, -.72, 2.0)], bev=.04, seg=2), WHITE, BODY, parent="body_core")
make("head", ico((.27, .3, .27), (0, -.86, 1.92), 1), WHITE, HEAD, parent="neck")
# joue / arcade : bloc blanc facetté sur l'arrière de la tête (bord anguleux visible sur la capture)
make("head_back", hull([(-.2, -.7, 1.75), (.2, -.7, 1.75), (-.22, -.6, 2.0), (.22, -.6, 2.0), (-.15, -.95, 2.12), (.15, -.95, 2.12),
                        (-.2, -.75, 1.7), (.2, -.75, 1.7)], bev=.03, seg=2), WHITE, HEAD, parent="head")
# bec : gros bec turquoise de profil, droit puis recourbé vers le bas
bu = hull([(-.11, -1.05, 2.0), (.11, -1.05, 2.0), (-.12, -1.05, 1.82), (.12, -1.05, 1.82),
           (-.09, -1.25, 1.98), (.09, -1.25, 1.98), (-.09, -1.25, 1.84), (.09, -1.25, 1.84),
           (-.05, -1.42, 1.93), (.05, -1.42, 1.93), (-.05, -1.44, 1.8), (.05, -1.44, 1.8),
           (-.04, -1.42, 1.6), (.04, -1.42, 1.6), (0, -1.36, 1.55)], bev=.015, seg=1)
make("beak_up", bu, BEAK, HEAD, parent="head")
make("beak_low", hull([(-.09, -1.05, 1.8), (.09, -1.05, 1.8), (-.09, -1.05, 1.64), (.09, -1.05, 1.64),
                       (-.06, -1.3, 1.76), (.06, -1.3, 1.76), (-.06, -1.3, 1.64), (.06, -1.3, 1.64), (0, -1.36, 1.66)], bev=.01), BEAK, HEAD, parent="head")
# yeux : amande jaune aplatie sur le flanc de la tête + coin sombre (sourcil) ; gorge orange sous le bec
HC, HR = Vector((0, -.86, 1.92)), Vector((.27, .3, .27))
def surf(d, k=1.02):
    d = Vector(d).normalized()
    return HC + Vector((d.x * HR.x, d.y * HR.y, d.z * HR.z)) * k
for s, k in ((1, "R"), (-1, "L")):
    make("eye_" + k, ico((.02, .105, .085), (s * .262, -.91, 1.98), 1), YC, HEAD, parent="head", smooth=False)
    make("pupil_" + k, hull([(s * .271, -1.02, 2.0), (s * .271, -.9, 2.07), (s * .271, -.97, 1.93),
                             (s * .279, -1.0, 1.99), (s * .279, -.92, 2.05), (s * .279, -.96, 1.95)]), PUP, HEAD, parent="eye_" + k, smooth=False)
    make("brow_" + k, hull([(s * .2, -.74, 2.12), (s * .27, -.85, 2.06), (s * .27, -1.04, 2.04), (s * .2, -1.0, 2.14),
                            (s * .18, -.8, 2.06), (s * .24, -.9, 2.02)], bev=.01), WHITE, HEAD, parent="head")
    pts = [surf(d, 1.0) for d in ((s * .9, -.55, -.5), (s * .95, .05, -.3), (s * .8, -.05, -.8), (s * .85, -.7, -.7))]
    make("mouth_" + k, hull(pts + [p_ + Vector((s * .025, 0, 0)) for p_ in pts]), EYE, HEAD, parent="head", smooth=False)
# crête : grande lame jaune triangulaire dressée (pointe vers l'arrière), grande tache blanche
make("crest", hull([(-.035, -1.05, 2.08), (.035, -1.05, 2.08), (-.035, -.42, 2.12), (.035, -.42, 2.12),
                    (-.03, -.3, 2.38), (.03, -.3, 2.38)], bev=.0), YC, HEAD, parent="head", smooth=False)
for s, k in ((1, "R"), (-1, "L")):
    make("crest_spot_" + k, ico((.012, .07, .085), (s * .037, -.43, 2.17), 1), SPOT, HEAD, parent="crest", smooth=False)

# ----------------------------------------------------------------------- ailes
def wing(s, k, XF, sc=1.0):
    sh = Vector((s * .25, -.2, 1.78)); wr = Vector((s * 1.35, -.02, 2.08)); tip = Vector((s * 2.1, .12, 2.22))
    fing = Vector((s * 1.9, .22, 2.14)); rear = Vector((s * .5, .36, 1.78)); mid = Vector((s * 1.2, .2, 2.02))
    L_ = lambda v: sh + (v - sh) * sc
    wr, tip, fing, rear, mid = L_(wr), L_(tip), L_(fing), L_(rear), L_(mid)
    make("shoulder_" + k, ico((.17, .2, .17), sh, 1), WHITE, XF, parent="body_core")
    make("wing_arm_" + k, merge(seg3(sh, (sh + wr) / 2 + Vector((0, 0, .02)), .075, .055), seg3((sh + wr) / 2 + Vector((0, 0, .02)), wr, .055, .045)), WHITE, XF, parent="shoulder_" + k)
    make("wing_arm2_" + k, seg3(wr, tip, .045, .035), WHITE, XF, parent="wing_arm_" + k)
    make("wing_finger_" + k, seg3(wr, fing, .04, .025), WHITE, XF, parent="wing_arm_" + k)
    # membrane : polygone plat épais de 4 cm
    pts = [sh, wr, tip, fing, mid, rear, sh + Vector((0, .35, -.05))]
    th = Vector((0, 0, .02))
    make("wing_membrane_" + k, hull([p + th for p in pts] + [p - th for p in pts]), YW, XF, parent="wing_arm_" + k, smooth=False)
    # bande blanche centrale de la membrane
    inner = [sh + Vector((s * .15, .2, 0)), wr + Vector((s * -.1, .12, 0)), tip + Vector((s * -.3, .12, 0)), mid + Vector((s * -.1, -.05, 0)), rear + Vector((s * .1, -.12, 0))]
    make("wing_white_" + k, hull([p + th * 1.5 for p in inner] + [p - th * .2 for p in inner]), WHITE, XF, parent="wing_membrane_" + k, smooth=False)
    make("wing_spot_" + k, hull([(s * .8 + s * a, .3 + b, 1.93) for a, b in ((-.08, 0), (.08, 0), (0, .09), (0, -.09))] +
                                 [(s * .8 + s * a, .3 + b, 1.97) for a, b in ((-.08, 0), (.08, 0), (0, .09), (0, -.09))]), SPOT, XF, parent="wing_membrane_" + k, smooth=False)
    make("spark_" + k, hull([tip + Vector((s * .05, 0, .12)) + v for v in (Vector((.06, 0, 0)), Vector((-.06, 0, 0)), Vector((0, .06, 0)), Vector((0, -.06, 0)), Vector((0, 0, .1)), Vector((0, 0, -.1)))]), GLOW, XF, parent="wing_membrane_" + k, smooth=False)
wing(1, "R", WR, P["wingR"]["sc"])
wing(-1, "L", WL, P["wingL"]["sc"])

# ----------------------------------------------------------------------- pattes + pieds turquoise
for s, k in ((1, "R"), (-1, "L")):
    x = s * .14
    make("leg_" + k, ico((.11, .13, .2), (x, .08, 1.36), 2, eul(8, 0, 0)), WHITE, BODY, parent="body_core")
    make("foot_" + k, hull([(x - .09, .02, 1.12), (x + .09, .02, 1.12), (x - .1, -.16, 1.1), (x + .1, -.16, 1.1),
                            (x - .08, .02, 1.2), (x + .08, .02, 1.2), (x - .08, -.12, 1.2), (x + .08, -.12, 1.2)], bev=.02), FEET, BODY, parent="leg_" + k)
    toes = [seg3((x + dx, -.12, 1.14), (x + dx * 1.4, -.24, 1.06), .035, .02, 5) for dx in (-.06, 0, .06)]
    make("claw_" + k, merge(*toes), FEET, BODY, parent="foot_" + k)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "ptero_jaune_blanc.blend"))

# ======================================================================= caméra de la capture
CAP = dict(res=(640, 950), fov=40, dist=7.0, height=1.9, pitch=5.0, yaw=0.0, shift=(0.0, 0.0), look=(0, 0, 1.9))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = int(os.environ.get('SAMPLES', 48))
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.85, 0.88, 0.95, 1); wn["Background"].inputs[1].default_value = 1.15
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Generated"], sp.inputs[0]); wl.new(sp.outputs["Z"], ramp.inputs[0]); wl.new(ramp.outputs[0], sky.inputs[0])
ramp.color_ramp.elements[0].position = 0.25; ramp.color_ramp.elements[0].color = (0.25, 0.56, 0.76, 1)
ramp.color_ramp.elements[1].position = 0.5; ramp.color_ramp.elements[1].color = (0.46, 0.62, 0.74, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=900); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 450
chk.inputs["Color1"].default_value = (.1, .12, .19, 1); chk.inputs["Color2"].default_value = (.12, .14, .22, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.9; sun.color = (1.0, .96, .9); sun.angle = math.radians(10)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(50), math.radians(10), math.radians(-30))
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
