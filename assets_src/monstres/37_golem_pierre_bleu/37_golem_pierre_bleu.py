# Golem de pierre bleu (fiche 37) - modélisation bmesh fidèle à reference.jpg.
# Usage : blender --background --python 37_golem_pierre_bleu.py -- <dossier_fiche> <dossier_sortie> [vues]
#   vues : capture, face, profil, dessus, trois_quarts
# Méthode : caméra calée sur la capture (FOV 40, horizon y=247), puis chaque pièce est posée par ses
# points-pixels de la capture (P(px,py,profondeur)) -> hulls convexes facettés, chanfreinés.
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
coll = bpy.data.collections.new("monster_37_golem_pierre_bleu")
scene.collection.children.link(coll)

# ======================================================================= matériaux
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
CAPTURE_HEX = dict(stone_cream="#F1E3D6", stone_shade="#E2C8B3", armor_blue="#4F7FD8", fist_dark="#5E5878", leg_dark="#3A3550")  # teintes lues sur la capture
pal = [dict(c, hex=CAPTURE_HEX.get(c["id"], c["hex"])) for c in spec["palette"]] + [   # ajouts lus sur la capture (hors spec)
    dict(id="gold_handle", hex="#C9953F", finish="matte"),
    dict(id="socket_red", hex="#6B2A1A", finish="matte"),
    dict(id="claw_black", hex="#1A1522", finish="matte"),
    dict(id="slab_cream", hex="#E4D2C4", finish="matte"),
    dict(id="slab_shade_dk", hex="#DDC8BA", finish="matte"),
    dict(id="slab_shade", hex="#F0DDD0", finish="matte"),
    dict(id="slab_base_beige", hex="#DCC4AE", finish="matte"),
    dict(id="fist_body", hex="#47425F", finish="matte"),
]
for c in pal:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .5, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0
    M[c["id"]] = m

# ======================================================================= outils bmesh
def chamfer(bm, off, seg=1):
    if off > 0:
        bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=off, offset_type='OFFSET',
                        segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)

def hull(points, bev=0.0, seg=1):
    bm = bmesh.new()
    for p in points: bm.verts.new(Vector(p))
    res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if junk: bmesh.ops.delete(bm, geom=junk, context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(2), verts=bm.verts[:], edges=bm.edges[:])
    chamfer(bm, bev, seg)
    return bm

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

OBJ = {}
SMOOTH_ANGLE = math.radians(32)

def make(name, bm, mat, parent=None, smooth=True, mat_fn=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    center = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-center, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ids = list(mat) if isinstance(mat, (tuple, list)) else [mat]
    for i in ids: me.materials.append(M[i])
    if mat_fn:
        for p in me.polygons: p.material_index = mat_fn(p, p.center + center)
    if smooth:
        me.shade_smooth(); me.set_sharp_from_angle(angle=SMOOTH_ANGLE)
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= caméra de la capture
CAP = dict(res=(640, 950), fov=40.0, pitch=9.9, cam=Vector((0.45, -4.5, 0.0)))
F = (CAP["res"][1] / 2) / math.tan(math.radians(CAP["fov"] / 2))
CX, CY = CAP["res"][0] / 2, CAP["res"][1] / 2
sp, cp = math.sin(math.radians(CAP["pitch"])), math.cos(math.radians(CAP["pitch"]))
FWD, UPV, RGT = Vector((0, cp, -sp)), Vector((0, sp, cp)), Vector((1, 0, 0))

def ray(px, py):
    return FWD + RGT * ((px - CX) / F) - UPV * ((py - CY) / F)

# hauteur de caméra : le bas des bottes (px 355,717 à profondeur 4.4) est à z=0
CAP["cam"].z = -(ray(355, 717) * 4.4).z
CAP["loc"] = CAP["cam"]

def P(px, py, d):
    """Point monde vu au pixel (px,py) de la capture, à la profondeur d le long de l'axe de la caméra.
    Un point qui passerait sous le sol (z<0) est ramené sur le sol le long de son rayon : même pixel."""
    r = ray(px, py); v = CAP["loc"] + r * d
    if v.z < 0 and r.z < 0:
        v = CAP["loc"] + r * (-CAP["loc"].z / r.z)
    return v

def A(x, y): return (230 + x / 2, 260 + y / 2)   # coordonnées du recadrage ×2 « a » (golem)
def B(x, y): return (50 + x / 2, 200 + y / 2)    # coordonnées du recadrage ×2 « b » (dalle)

def shrink(pts, k):
    c = (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))
    return [(c[0] + (p[0] - c[0]) * k, c[1] + (p[1] - c[1]) * k) for p in pts]

def poly(name, pts, d, th=.3, bulge=.04, mat="stone_cream", parent=None, bev=.012, back=.8, bend=0.0, smooth=True, mat_fn=None, tilt=0.0, mid=.86, jit=0.0, jitm=0.0, ytilt=0.0):
    """Pièce facettée : contour pixel `pts` à la profondeur d, ventre vers la caméra, dos réduit.
    tilt : variation de profondeur (m) de gauche (-) à droite (+) sur la pièce."""
    xs = [p[0] for p in pts]; x0, x1 = min(xs), max(xs)
    ys = [p[1] for p in pts]; y0, y1 = min(ys), max(ys)
    def dd(p): return d + tilt * ((p[0] - x0) / max(1, x1 - x0) - .5) + ytilt * (.5 - (p[1] - y0) / max(1, y1 - y0))
    rg = random.Random(name)
    front = [P(p[0], p[1], dd(p)) for p in pts]
    mid = [P(q[0], q[1], dd(p) - bulge + rg.uniform(-jitm, jitm)) for p, q in zip(pts, shrink(pts, mid))]
    bk = [P(q[0], q[1], dd(p) + th * (1 + rg.uniform(-jit, jit))) for p, q in zip(pts, shrink(pts, back))]
    return make(name, hull(front + mid + bk, bev=bev * .65), mat, parent=parent, smooth=smooth, mat_fn=mat_fn)

CR, SH = "stone_cream", "stone_shade"
BL, FD, LD = "armor_blue", "fist_dark", "leg_dark"

def proj(c):
    v = c - CAP["loc"]; dep = v.dot(FWD)
    return CX + F * v.dot(RGT) / dep, CY - F * v.dot(UPV) / dep

def ridge(px):   # arête qui sépare le plastron crème du bas du ventre ombré (lue sur la capture)
    pts = [(335, 520), (412, 553), (522, 523)]
    if px <= pts[1][0]: return pts[0][1] + (pts[1][1] - pts[0][1]) * (px - pts[0][0]) / (pts[1][0] - pts[0][0])
    return pts[1][1] + (pts[2][1] - pts[1][1]) * (px - pts[1][0]) / (pts[2][0] - pts[1][0])

# ======================================================================= TORSE (cream haut, beige ombré bas)
tbm = hull([P(*A(x, y), 4.55) for x, y in [(215, 470), (290, 430), (520, 425), (590, 480), (592, 560), (540, 620), (470, 700), (400, 712), (340, 640), (280, 590), (225, 520)]] +
                   [P(*A(x, y), 4.50 - .06) for x, y in [(300, 480), (500, 480), (460, 640)]] +
                   [P(*A(x, y), 5.2) for x, y in [(260, 480), (520, 470), (540, 580), (440, 690), (350, 640)]], bev=.0)
for q0, q1 in (((335, 520), (412, 553)), ((412, 553), (522, 523))):   # coupe nette suivant l'arête de la capture
    nrm = ray(*q0).cross(ray(*q1)).normalized()
    bmesh.ops.bisect_plane(tbm, geom=tbm.verts[:] + tbm.edges[:] + tbm.faces[:], plane_co=CAP["loc"], plane_no=nrm)
chamfer(tbm, .02)
make("torso", tbm, (CR, SH), mat_fn=lambda p, c: 1 if proj(c)[1] > ridge(proj(c)[0]) + .5 else 0)

make("hips", hull([P(*A(x, y), 4.75) for x, y in [(330, 620), (560, 560), (610, 640), (560, 740), (420, 730), (340, 700)]] +
                  [P(*A(x, y), 5.1) for x, y in [(380, 650), (540, 620), (480, 720)]], bev=.015), LD, parent="torso")

# ======================================================================= TÊTE
poly("head_socket", [A(215, 250), A(600, 245), A(595, 300), A(505, 340), A(300, 340), A(222, 312)], 4.52, th=.45, bulge=.0, mat="socket_red", parent="torso", bev=.006)
poly("head", [(325, 362), (337, 322), (380, 307), (410, 305), (413, 408), (408, 421), (385, 421), (340, 385)],
     4.50, th=.65, bulge=.02, mat=CR, parent="torso", bev=.014, back=.84, mid=.95, ytilt=.05, jitm=.008)
poly("head_r", [(405, 306), (480, 310), (552, 318), (558, 350), (525, 378), (500, 386), (412, 408), (405, 330)],
     4.50, th=.65, bulge=.02, mat=CR, parent="head", bev=.014, back=.84, mid=.95, ytilt=.05, jitm=.008)
poly("head_crest", [(385, 322), (392, 296), (420, 278), (470, 290), (487, 305), (484, 322), (440, 352), (422, 358), (390, 345)], 4.40, th=.3, bulge=.012, mat=CR, parent="head", bev=.01, back=.95, mid=.96, ytilt=.10, jitm=.01)
poly("head_crest_face", [(383, 312), (394, 298), (438, 296), (440, 350), (424, 358), (386, 346)], 4.37, th=.12, bulge=.03, mat=CR, parent="head_crest", bev=.01, back=.9, mid=.9, ytilt=.1)
poly("jaw", [(352, 424), (385, 423), (430, 428), (432, 470), (418, 483), (372, 481), (350, 470), (343, 440)], 4.33, th=.5, bulge=.06, mat=CR, parent="head", bev=.018, jitm=.01)
poly("jaw_r", [(432, 428), (470, 426), (483, 432), (482, 466), (445, 470), (432, 470)], 4.36, th=.45, bulge=.05, mat=CR, parent="head", bev=.016, jitm=.01)
for nm, pts in (("eye_left", [A(240, 262), A(292, 290), A(284, 314), A(246, 302)]),
                ("eye_right", [A(398, 304), A(440, 284), A(497, 284), A(490, 316), A(410, 324)])):
    poly(nm, pts, 4.34, th=.02, bulge=.0, mat="eye_yellow", parent="head_socket", bev=.0, smooth=False)

# ======================================================================= ÉPAULES BLEUES
poly("shoulder_crest_left", [A(165, 238), A(212, 225), A(242, 255), A(238, 372), A(200, 388), A(168, 332)], 4.55, th=.3, bulge=.04, mat=BL, parent="torso", bev=.015)
poly("shoulder_left", [A(25, 402), A(130, 300), A(168, 322), A(250, 402), A(236, 500), A(130, 524), A(60, 472)], 4.48, th=.55, bulge=.08, mat=BL, parent="torso", bev=.02)
poly("shoulder_crest_right", [A(505, 332), A(600, 242), A(700, 206), A(696, 272), A(640, 332), A(560, 402), A(510, 412)], 4.45, th=.4, bulge=.06, mat=BL, parent="torso", bev=.02)
poly("shoulder_right", [A(545, 420), A(600, 352), A(740, 316), A(830, 342), A(830, 500), A(700, 548), A(600, 562), A(552, 500)], 4.36, th=.6, bulge=.1, mat=BL, parent="torso", bev=.02)

# ======================================================================= BRAS
poly("arm_dark_left", [A(66, 490), A(150, 500), A(236, 522), A(172, 624), A(98, 624)], 4.65, th=.3, bulge=.04, mat=FD, parent="torso")
poly("arm_dark_right", [A(600, 540), A(830, 535), A(830, 600), A(650, 606)], 4.5, th=.3, bulge=.04, mat=FD, parent="torso")
poly("forearm_right", [A(590, 612), A(640, 570), A(830, 575), A(830, 775), A(785, 770), A(700, 685), A(590, 662)], 4.28, th=.5, bulge=.08, mat=CR, parent="arm_dark_right", bev=.02)
poly("forearm_left", [B(290, 580), B(400, 570), B(456, 640), B(458, 780), B(430, 812), B(300, 822)], 4.4, th=.5, bulge=.05, mat=CR, parent="arm_dark_left", bev=.02)

# poing droit : bloc sombre + 3 rouleaux de phalanges épais (séparés par des rainures) + pouce
poly("fist_right", [A(548, 692), A(600, 650), A(700, 648), A(792, 722), A(800, 812), A(742, 880), A(652, 884), A(560, 800)], 4.22, th=.55, bulge=.06, mat="fist_body", parent="forearm_right", bev=.02, back=.9, jit=.15, jitm=.01)
for i, (a, b) in enumerate((((606, 662), (760, 712)), ((598, 730), (772, 792)), ((608, 798), (748, 856)))):
    poly("fist_right_roll%d" % i, [A(a[0], a[1] - 24), A(b[0], b[1] - 24), A(b[0] + 12, b[1] + 18), A(a[0] + 6, a[1] + 28)], 4.16, th=.3, bulge=.06, mat=FD, parent="fist_right", bev=.014, back=.9, mid=.9, jit=.1, jitm=.012)
poly("fist_right_thumb", [(508, 612), (524, 592), (552, 588), (562, 612), (546, 642), (516, 644)], 4.10, th=.2, bulge=.07, mat=FD, parent="fist_right", bev=.012, mid=.88, jitm=.01)
poly("hand_plate", [A(452, 765), A(488, 722), A(544, 722), A(584, 832), A(504, 852)], 4.3, th=.2, bulge=.05, mat=CR, parent="forearm_right", bev=.012)

# poing gauche (derrière la dalle) : rouleaux épais + poignées dorées
poly("fist_left", [B(112, 745), B(142, 610), B(250, 582), B(322, 592), B(302, 812), B(182, 794)], 4.38, th=.5, bulge=.05, mat="fist_body", parent="forearm_left", bev=.02, back=.9, jit=.15)
for i, (y0, y1) in enumerate(((602, 658), (684, 738), (748, 800))):
    poly("fist_left_roll%d" % i, [B(122, y0 + 6 * i), B(300 if i == 0 else 238, y0 - 8 + 14 * (i > 0)), B(300 if i == 0 else 242, y1 - 4 + 14 * (i > 0)), B(112, y1 + 8 + 2 * i)], 4.32, th=.28, bulge=.06, mat=FD, parent="fist_left", bev=.014, back=.9, mid=.9, jit=.1, jitm=.012)
poly("handle_top", [B(130, 508), B(242, 504), B(246, 562), B(150, 592)], 4.45, th=.1, bulge=.02, mat="gold_handle", parent="fist_left", bev=.01)
poly("handle_bottom", [B(110, 792), B(172, 786), B(218, 802), B(222, 842), B(114, 832)], 4.45, th=.1, bulge=.02, mat="gold_handle", parent="fist_left", bev=.01)

# ======================================================================= JAMBES
poly("thigh_left", [A(198, 642), A(262, 614), A(332, 642), A(385, 734), A(342, 762), A(290, 724)], 4.7, th=.5, bulge=.05, mat=LD, parent="hips")
poly("knee_plate_left", [A(95, 742), A(165, 650), A(215, 662), A(365, 782), A(358, 852), A(300, 832)], 4.3, th=.5, bulge=.06, mat=CR, parent="thigh_left", bev=.02)
poly("boot_left", [A(100, 782), A(200, 762), A(330, 772), A(396, 802), A(396, 882), A(330, 918), A(158, 918), A(152, 800)], 4.35, th=.5, bulge=.05, mat=LD, parent="thigh_left", bev=.02)
poly("toe_left_a", [A(55, 872), A(100, 782), A(152, 790), A(156, 917), A(90, 908)], 4.28, th=.4, bulge=.04, mat=LD, parent="boot_left", bev=.015)
poly("foot_right", [A(470, 882), A(512, 802), A(592, 812), A(592, 950), A(482, 942)], 4.4, th=.5, bulge=.05, mat=LD, parent="hips", bev=.02)
poly("foot_right_b", [A(598, 812), A(652, 882), A(738, 882), A(732, 934), A(600, 952)], 4.45, th=.5, bulge=.05, mat=LD, parent="foot_right", bev=.02)
poly("claw_left", [A(412, 822), A(505, 850), A(522, 892)], 4.15, th=.12, bulge=.05, mat="claw_black", parent="foot_right", bev=0, smooth=False, back=.4, mid=.7)
poly("claw_right", [A(700, 886), A(738, 878), A(732, 934)], 4.2, th=.12, bulge=.05, mat="claw_black", parent="foot_right", bev=0, smooth=False, back=.4, mid=.7)

# ======================================================================= DALLE DE PIERRE tenue par la main gauche
SD = 4.8
poly("slab", [B(60, 200), B(160, 40), B(300, 40), B(500, 40), B(490, 140), B(300, 150), B(310, 720), B(140, 730), B(92, 430), B(96, 242)],
     SD, th=.65, bulge=.05, mat="slab_shade_dk", parent="torso", bev=.02, back=.84, mid=.93, jit=.3, jitm=.03)
poly("slab_wing", [B(300, 140), B(500, 128), B(612, 135), B(602, 242), B(545, 305), B(492, 565), B(300, 585)],
     SD - .05, th=.6, bulge=.05, mat="slab_shade_dk", parent="slab", bev=.02, back=.84, mid=.93, jit=.3, jitm=.03)
poly("slab_face_left", [B(58, 202), B(160, 132), B(305, 142), B(312, 545), B(140, 545), B(92, 430), B(96, 242)], SD - .09, th=.1, bulge=.02, mat="slab_shade", parent="slab", bev=.015)
poly("slab_base", [B(75, 598), B(92, 750), B(118, 892), B(332, 916), B(422, 862), B(442, 760), B(300, 700), B(310, 600)], SD + .02, th=.65, bulge=.06, mat="slab_base_beige", parent="slab", bev=.02, back=.85, jit=.25, jitm=.03)
poly("slab_pad_blue", [B(26, 378), B(72, 266), B(130, 250), B(200, 266), B(186, 420), B(110, 412), B(60, 442)], SD - .25, th=.3, bulge=.07, mat=BL, parent="slab", bev=.02)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "golem_pierre_bleu.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = int(os.environ.get("SAMP", 40))
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W"); world.use_nodes = True
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.80, 0.82, 0.90, 1); wn["Background"].inputs[1].default_value = .85
# ciel vu par la caméra : dégradé horizon -> zénith
tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Window"], sep.inputs[0]); wl.new(sep.outputs["Y"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = .76; ramp.color_ramp.elements[0].color = (.60, .66, .66, 1)
ramp.color_ramp.elements[1].position = 1.0; ramp.color_ramp.elements[1].color = (.31, .60, .74, 1)
sky = wn.new("ShaderNodeBackground")
wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=300); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground"); gp = gmat.node_tree.nodes["Principled BSDF"]
gn = gmat.node_tree.nodes; gl = gmat.node_tree.links
gtc = gn.new("ShaderNodeTexCoord")
chk = gn.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 3.2
chk.inputs["Color1"].default_value = (.27, .31, .45, 1); chk.inputs["Color2"].default_value = (.235, .27, .40, 1)
gl.new(gtc.outputs["Object"], chk.inputs["Vector"])
cd = gn.new("ShaderNodeCameraData"); mr = gn.new("ShaderNodeMapRange")
mr.inputs["From Min"].default_value = 7; mr.inputs["From Max"].default_value = 70; mr.inputs["To Min"].default_value = 1.0; mr.inputs["To Max"].default_value = .22
gl.new(cd.outputs["View Distance"], mr.inputs["Value"])
mx = gn.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs["Factor"].default_value = 1.0
gl.new(chk.outputs["Color"], mx.inputs["A"])
mrc = gn.new("ShaderNodeCombineColor"); gl.new(mr.outputs["Result"], mrc.inputs[0]); gl.new(mr.outputs["Result"], mrc.inputs[1]); gl.new(mr.outputs["Result"], mrc.inputs[2])
gl.new(mrc.outputs["Color"], mx.inputs["B"])
gl.new(mx.outputs["Result"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.7; sun.color = (1.0, .97, .94); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(48), math.radians(8), math.radians(-28))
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
    co.location = CAP["loc"]; co.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, 0)
    shoot("capture_alpha", co, CAP["res"], transparent=True)
    shoot("capture", co, CAP["res"])
Dd = size * 4
views = {"face": Vector((0, -Dd, 0)), "profil": Vector((-Dd, 0, 0)),
         "dessus": Vector((0, -0.001, Dd)), "trois_quarts": Vector((Dd * .7, -Dd * .7, size * .8))}
for name, pos in views.items():
    if name not in only: continue
    cam = bpy.data.cameras.new("cam_" + name); cam.type = "ORTHO"; cam.ortho_scale = size * 1.15
    cam.clip_end = 1000
    co = bpy.data.objects.new("cam_" + name, cam); co.location = center + pos
    scene.collection.objects.link(co)
    tr = co.constraints.new("TRACK_TO"); tr.target = tgt; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
    shoot(name, co, (640, 640))
print("rendu OK", out_dir)
