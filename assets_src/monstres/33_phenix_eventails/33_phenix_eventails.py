# Phénix éventails (33) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 33_phenix_eventails.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_33_phenix_eventails")
scene.collection.children.link(coll)

# ======================================================================= matériaux
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .4, "metal": .3, "emissive": .6}[c["finish"]]
    M[c["id"]] = m

# ======================================================================= outils bmesh (coordonnées monde)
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
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    chamfer(bm, bev, seg)
    return bm

def ico(r, loc, sub=2, rot=None):
    """Icosphère facettée déformée (r = rayons x,y,z), orientation rot=(rx,ry,rz) deg."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    if rot: bmesh.ops.transform(bm, matrix=Euler([math.radians(a) for a in rot]).to_matrix().to_4x4(), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector(loc), verts=bm.verts)
    return bm

def disc_y(r, y0, y1, x, z, n=16, r1=None):
    """Disque d'axe Y (face avant en y0)."""
    r1 = r if r1 is None else r1
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        pts += [(x + r * math.cos(a), y0, z + r * math.sin(a)), (x + r1 * math.cos(a), y1, z + r1 * math.sin(a))]
    return hull(pts)

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None):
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

# ======================================================================= caméra de la capture
CAP = dict(res=(640, 950), fov=40, dist=8.5, height=2.6, pitch=6.9, yaw=20.0, shift=(0.0, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
CAP_R = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()
FPX = (CAP["res"][1] / 2) / math.tan(math.radians(CAP["fov"]) / 2)

def P(px, py, y=0.0):
    """Pixel de la capture -> point monde du plan Y=y (repère du monstre, regarde vers -Y)."""
    W, H = CAP["res"]
    cx = W / 2 + CAP["shift"][0] * H; cy = H / 2 - CAP["shift"][1] * H
    v = CAP_R @ Vector(((px - cx) / FPX, -(py - cy) / FPX, -1.0))
    t = (y - CAP["loc"].y) / v.y
    return CAP["loc"] + v * t

def Pm(px, py, y=0.0):  # même chose, mais renvoie un tuple
    return tuple(P(px, py, y))

# ======================================================================= CORPS
R, CR, GO, WY, PR, CRM, EY = "body_red", "crest_pink", "gold_yellow", "wing_yellow", "pattern_red", "cream", "eye_dark"

# torse : poitrine + ventre + croupion
make("body", hull([Pm(292, 412, -.20), Pm(352, 404, -.20), Pm(292, 408, .22), Pm(358, 404, .22), Pm(274, 444, -.16), Pm(384, 446, -.14), Pm(280, 446, .26), Pm(386, 446, .26),
                   Pm(290, 500, -.14), Pm(388, 506, -.08), Pm(300, 502, .30), Pm(396, 506, .30), Pm(335, 518, .05), Pm(305, 478, -.20)], .02), R)
make("rump", hull([Pm(345, 468, .0), Pm(395, 462, .1), Pm(402, 500, .35), Pm(350, 518, .0), Pm(396, 512, .4), Pm(350, 470, .4)], .02), R, parent="body")
make("back_feathers", merge(*[hull([Pm(*a, .35), Pm(*b, .45), Pm(*c, .35), Pm(*a, .2)], .004) for a, b, c in (((388, 440), (420, 428), (410, 455)), ((392, 452), (432, 448), (416, 474)), ((392, 464), (428, 470), (408, 492)))]), CR, parent="body")
# poitrail crème + plastron jaune + liseré rouge
make("chest", hull([Pm(280, 398, -.26), Pm(350, 388, -.24), Pm(358, 414, -.26), Pm(322, 458, -.34), Pm(292, 432, -.34)], .01), CRM, parent="body")
make("chest_bib", hull([Pm(292, 416, -.33), Pm(336, 408, -.31), Pm(336, 432, -.33), Pm(315, 468, -.40), Pm(300, 440, -.38)], .008), GO, parent="chest")
make("chest_edge", hull([Pm(298, 448, -.30), Pm(335, 440, -.30), Pm(318, 478, -.36), Pm(306, 466, -.35)], .008), R, parent="body")

# cou + tête
make("neck", hull([Pm(300, 388, -.12), Pm(350, 385, -.12), Pm(360, 420, -.05), Pm(300, 428, -.08)], .02), R, parent="body")
make("head", ico((.225, .235, .23), Pm(323, 368, -.18), 1, (0, 0, 15)), R, parent="neck")
make("beak", hull([Pm(300, 372, -.42), Pm(330, 388, -.36), Pm(322, 404, -.34), Pm(280, 396, -.52), Pm(284, 412, -.50), Pm(308, 418, -.40), Pm(298, 378, -.34)], .008), GO, parent="head")
make("crest_a", hull([Pm(292, 355, -.2), Pm(345, 352, -.12), Pm(335, 328, -.1), Pm(308, 322, -.18), Pm(288, 338, -.22)], .006), CR, parent="head")
make("crest_b", hull([Pm(285, 352, -.22), Pm(312, 344, -.18), Pm(300, 322, -.1), Pm(282, 334, -.2)], .006), R, parent="head")
make("crest_d", hull([Pm(315, 345, -.12), Pm(350, 344, -.08), Pm(345, 326, -.02), Pm(325, 322, -.1)], .006), CR, parent="head")
make("crest_c", hull([Pm(335, 358, -.12), Pm(362, 368, -.02), Pm(358, 384, -.02), Pm(340, 388, -.12), Pm(330, 376, -.18)], .008), R, parent="head")
make("eye", hull([Pm(314, 374, -.40), Pm(328, 372, -.39), Pm(327, 381, -.4), Pm(314, 383, -.41), Pm(321, 377, -.44)]), EY, parent="head", smooth=False)

# bras + épaules
SL, SR = P(225, 385, 0.0), P(428, 398, 0.0)
make("arm_L", hull([Pm(272, 392, -.06), Pm(272, 440, -.06), Pm(236, 414, 0), Pm(240, 372, 0), Pm(272, 392, .22), Pm(272, 440, .2)], .015), R, parent="body")
make("arm_R", hull([Pm(360, 395, -.06), Pm(362, 442, -.06), Pm(420, 420, 0), Pm(420, 382, 0), Pm(360, 395, .22), Pm(362, 442, .2)], .015), R, parent="body")
for s, S, nm in ((-1, SL, "L"), (1, SR, "R")):
    make("shoulder_" + nm, ico((.17, .17, .17), S, 1), GO, parent="arm_" + nm)
    make("shoulder_cap_" + nm, disc_y(.10, S.y - .20, S.y - .15, S.x, S.z, 14), GO, parent="shoulder_" + nm, smooth=False)

# ======================================================================= ÉVENTAILS
# bouts de lames mesurés sur la capture (px) : (x, y) du milieu de la pointe
TIPS_L = [(103, 233), (77, 253), (63, 310), (68, 363), (123, 425), (187, 462), (227, 466), (257, 452)]
TIPS_R = [(523, 240), (587, 273), (623, 310), (650, 368), (620, 427), (573, 467), (545, 485), (480, 480)]
SHP = {"L": ((225, 385), TIPS_L), "R": ((428, 398), TIPS_R)}

def face_pts(S, u, v, s0, s1, w0, w1, n_off, thick):
    """Prisme (lame) : de s0 à s1 le long de u, demi-largeurs w0->w1 selon v, face avant à n_off."""
    pts = []
    for s, w in ((s0, w0), (s1, w1)):
        for t in (-w, w):
            for k in (-thick, thick):
                pts.append(S + u * s + v * t + Vector((0, n_off + k, 0)))
    return pts

def swirl(S, u, v, s_c, t_c, r, y, w, a0=200, a1=520, flip=1):
    """Volute : ruban plat prismatique le long d'un arc de rayon décroissant (1 seul solide)."""
    N = 10; pts = []
    for i in range(N + 1):
        a = math.radians(a0 + (a1 - a0) * i / N); rr = r * (1 - .55 * i / N)
        pts.append(S + u * (s_c + rr * math.cos(a)) + v * (t_c + flip * rr * math.sin(a)) + Vector((0, y, 0)))
    bm = bmesh.new(); L = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, N)] - pts[max(i - 1, 0)]); d.y = 0; d.normalize()
        n = Vector((d.z, 0, -d.x)) * (w / 2) * (1.0 - .5 * i / N + .1)
        L.append([bm.verts.new(p + n), bm.verts.new(p - n), bm.verts.new(p - n + Vector((0, -.008, 0))), bm.verts.new(p + n + Vector((0, -.008, 0)))])
    for i in range(N):
        for k in range(4):
            bm.faces.new((L[i][k], L[i][(k + 1) % 4], L[i + 1][(k + 1) % 4], L[i + 1][k]))
    bm.faces.new(L[0][::-1]); bm.faces.new(L[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return [bm]

for side, nm in ((-1, "L"), (1, "R")):
    (spx, spy), tips = SHP[nm]
    S = P(spx, spy, 0.0)
    for i, (tx, ty) in enumerate(tips):
        yo = -0.012 * (len(tips) - i) if nm == "L" else -0.012 * (len(tips) - i)
        T = P(tx, ty, yo); d = T - S; d.y = 0
        L = d.length; u = d.normalized(); v = Vector((-u.z, 0, u.x)) * side * -1
        wt = max(.09, L * .15) * (1.0 if i < 6 else .85)
        sl = merge(hull(face_pts(S + Vector((0, yo, 0)), u, v, .15, L, .035, wt, 0, .018), .006),
                   hull([S + Vector((0, yo, 0)) + u * L + v * wt + Vector((0, 0, 0)) , S + u * (L + wt * .25) + v * 0 + Vector((0, yo, 0)),
                         S + u * L - v * wt + Vector((0, yo, 0)), S + u * L + v * wt + Vector((0, yo - .018, 0)), S + u * (L + wt * .25) + Vector((0, yo - .018, 0)),
                         S + u * L - v * wt + Vector((0, yo - .018, 0)), S + u * L + v * wt + Vector((0, yo + .018, 0)),
                         S + u * L - v * wt + Vector((0, yo + .018, 0)), S + u * (L + wt * .25) + Vector((0, yo + .018, 0))]))
        make("slat_%d.%s" % (i + 1, nm), sl, WY, parent="shoulder_" + nm)
        # panneau intérieur doré
        inner = hull(face_pts(S + Vector((0, yo, 0)), u, v, .2, L - .035, .02, wt * .74, -.006, .016), .004)
        make("slat_panel_%d.%s" % (i + 1, nm), inner, GO, parent="slat_%d.%s" % (i + 1, nm))
        # motifs : 3 volutes rouges + cœur crème
        if i < 7:
            parts = []; cream = []
            for k, f in enumerate((.42, .62, .82)):
                rr = wt * (.58 - .07 * k)
                ss = L * f; tt = wt * .10 * (1 if k % 2 == 0 else -1)
                parts += swirl(S + Vector((0, yo, 0)), u, v, ss, tt, rr, -.034, max(.018, wt * .2), 190, 540, flip=1)
                cc = S + Vector((0, yo - .026, 0)) + u * (ss + rr * .15) + v * tt
                ring = []
                for q in range(10):
                    an = 2 * math.pi * q / 10
                    pq = cc + u * (rr * .75 * math.cos(an)) + v * (rr * .65 * math.sin(an))
                    ring += [pq, pq + Vector((0, -.006, 0))]
                cream.append(hull(ring))
            make("inlay_core_%d.%s" % (i + 1, nm), merge(*cream), CRM, parent="slat_%d.%s" % (i + 1, nm), smooth=False)
            make("inlay_%d.%s" % (i + 1, nm), merge(*parts), PR, parent="slat_%d.%s" % (i + 1, nm), smooth=False)
    # os rouge sur la lame du haut
    T0 = P(tips[0][0], tips[0][1], 0); d0 = T0 - S; d0.y = 0; u0 = d0.normalized(); v0 = Vector((-u0.z, 0, u0.x)) * side * -1
    make("wing_bone_" + nm, hull(face_pts(S, u0, v0, .12, .62, .07, .10, -.02, .04), .01), R, parent="shoulder_" + nm)

# ======================================================================= PATTES + SERRES
def leg_and_toes(nm, hip, knee, toes):
    make("leg_" + nm, hull([hip + Vector((-.07, -.05, 0)), hip + Vector((.07, .05, 0)), knee + Vector((-.06, -.04, 0)), knee + Vector((.06, .04, 0))], .008), GO, parent="body")
    t = [hull([knee + Vector((-.06, -.05, .03)), knee + Vector((.06, .05, .03)), ankle + Vector((-.06, 0, -.03)), ankle + Vector((.06, 0, -.03)),
               ankle + Vector((-.04, 0, .03)), ankle + Vector((.04, 0, .03)), (ankle + tip) / 2 + Vector((0, 0, .035)), (ankle + tip) / 2 + Vector((.0, 0, -.03)), tip + Vector((0, 0, -.045))], .006) for ankle, tip in toes]
    make("toes_" + nm, merge(*t), GO, parent="leg_" + nm)
yL = -.12
leg_and_toes("L", P(308, 492, yL), P(292, 540, yL - .05), [(P(292, 540, yL - .05), P(270, 541, yL - .30)), (P(292, 545, yL - .05), P(291, 573, yL - .32)), (P(294, 545, yL - .05), P(322, 568, yL - .28))])
leg_and_toes("R", P(375, 505, yL), P(375, 538, yL - .05), [(P(375, 538, yL - .05), P(348, 552, yL - .28)), (P(375, 542, yL - .05), P(373, 578, yL - .32)), (P(378, 540, yL - .05), P(412, 562, yL - .28))])

# ======================================================================= QUEUE
tf = []
for k, (a, b) in enumerate((((395, 478), (430, 512)), ((405, 472), (433, 488)), ((388, 488), (415, 525)))):
    A, B = P(a[0], a[1], .35), P(b[0], b[1], .6)
    w = .14; tf.append(hull([A + Vector((-w, -.02, 0)), A + Vector((w, .02, 0)), B + Vector((-w * 1.1, -.02, 0)), B + Vector((w * 1.1, .02, 0))], .005))
make("tail", merge(*tf), GO, parent="rump")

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "phenix_eventails.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W"); world.use_nodes = True
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.80, 0.82, 0.88, 1); wn["Background"].inputs[1].default_value = 1.4
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Object"], sp.inputs[0]); wl.new(sp.outputs["Z"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = (.47, .70, .84, 1)  # placeholder, réglé ci-dessous
ramp.color_ramp.elements[0].color = (0.49, 0.68, 0.83, 1); ramp.color_ramp.elements[1].position = .22
ramp.color_ramp.elements[1].color = (0.20, 0.51, 0.76, 1)
wl.new(ramp.outputs[0], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
GZ = 0.45
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=80); bmesh.ops.translate(gb, vec=(0, 0, GZ), verts=gb.verts); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexBrick"); chk.inputs["Scale"].default_value = 1.0
chk.offset = 0.0; chk.squash = 1.0
chk.inputs["Color1"].default_value = (.075, .082, .125, 1); chk.inputs["Color2"].default_value = (.09, .10, .15, 1)
chk.inputs["Mortar"].default_value = (.16, .18, .27, 1); chk.inputs["Mortar Size"].default_value = .015
chk.inputs["Brick Width"].default_value = 2.4; chk.inputs["Row Height"].default_value = 2.4
gtc = gmat.node_tree.nodes.new("ShaderNodeTexCoord"); gmat.node_tree.links.new(gtc.outputs["Object"], chk.inputs["Vector"])
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.2; sun.color = (1.0, .95, .88); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(38), math.radians(0), math.radians(25))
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
    cam.shift_x, cam.shift_y = CAP["shift"]; cam.clip_end = 500
    co = bpy.data.objects.new("cam_capture", cam); scene.collection.objects.link(co)
    co.location = CAP["loc"]; co.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
    shoot("capture_alpha", co, CAP["res"], transparent=True)
    shoot("capture", co, CAP["res"])
Dd = size * 4
views = {"face": Vector((0, -Dd, 0)), "profil": Vector((-Dd, 0, 0)),
         "dessus": Vector((0, -0.001, Dd)), "trois_quarts": Vector((Dd * .7, -Dd * .7, size * .8))}
for name, pos in views.items():
    if name not in only: continue
    cam = bpy.data.cameras.new("cam_" + name); cam.type = "ORTHO"; cam.ortho_scale = size * 1.15; cam.clip_end = 500
    co = bpy.data.objects.new("cam_" + name, cam); co.location = center + pos
    scene.collection.objects.link(co)
    tr = co.constraints.new("TRACK_TO"); tr.target = tgt; tr.track_axis = "TRACK_NEGATIVE_Z"; tr.up_axis = "UP_Y"
    shoot(name, co, (640, 640))
print("rendu OK", out_dir)
