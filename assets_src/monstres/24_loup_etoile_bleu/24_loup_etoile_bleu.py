# Loup étoile bleu (24) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 24_loup_etoile_bleu.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_24_loup_etoile_bleu")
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
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .75
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0   # 1.0 : couleur affichée = hex de la palette (vue Standard)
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

# ======================================================================= caméra de la capture (640x950)
W_, H_ = 640, 950
FOV, PITCH, YAW = 40.0, 10.0, 50.0
F_PX = (H_ / 2) / math.tan(math.radians(FOV / 2))
CAMR = Euler((math.radians(90 - PITCH), 0, math.radians(YAW))).to_matrix()
C_RIGHT, C_UP, C_FWD = CAMR @ Vector((1, 0, 0)), CAMR @ Vector((0, 1, 0)), -(CAMR @ Vector((0, 0, 1)))
CAM_H, CAM_D = 1.8, 5.0
CAMLOC = Vector((CAM_D * math.sin(math.radians(YAW)), -CAM_D * math.cos(math.radians(YAW)), CAM_H))

def ray(px, py):
    return (C_RIGHT * ((px - W_ / 2) / F_PX) + C_UP * (-(py - H_ / 2) / F_PX) + C_FWD)

def U(px, py, d):
    """point monde dont la profondeur (le long de l'axe de la caméra) vaut d, vu au pixel (px,py) de la capture"""
    return CAMLOC + ray(px, py) * d

def G(px, py):
    r = ray(px, py); t = -CAMLOC.z / r.z
    return CAMLOC + r * t, t

# recentre : le point (330,520) à 4.9 m de profondeur est placé en x=y=0
_p0 = U(330, 520, 4.9); CAMLOC = CAMLOC - Vector((_p0.x, _p0.y, 0))
_, dA = G(240, 700); _, dB = G(430, 745)
SLOPE = 0.0031
def dep(px):
    return (dA + dB) / 2 + SLOPE * (px - 335)
def Q(px, py, w=0.0, do=0.0):
    p = U(px, py, dep(px) + do)
    return p + Vector((w, 0, 0))
def MP(r_px, px=300, do=0.0):
    return r_px * (dep(px) + do) / F_PX

def cam_dir_to(p): return (Vector(p) - CAMLOC).normalized()

# ======================================================================= outils de forme propres au loup
X_ = Vector((1, 0, 0))
def ring_pts(c, t, rw, rd, n=6, rot=0.0, jit=0.0):
    t = Vector(t).normalized()
    a = (X_ - t * X_.dot(t))
    if a.length < .2: a = Vector((0, 1, 0)) - t * t.y
    a.normalize(); b = t.cross(a).normalized()
    out = []
    for i in range(n):
        ang = rot + 2 * math.pi * i / n
        k = 1 + jit * (1 if i % 2 else -1)
        out.append(Vector(c) + a * rw * k * math.cos(ang) + b * rd * k * math.sin(ang))
    return out

def loft(path, rws, rds, n=6, bev=0.0, rot=0.0, jit=0.0, caps=True):
    path = [Vector(p) for p in path]; rings = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)])
        rings.append(ring_pts(p, t, rws[i], rds[i], n, rot, jit))
    parts = [hull(rings[i] + rings[i + 1], bev=bev, seg=1) for i in range(len(rings) - 1)]
    return merge(*parts) if len(parts) > 1 else parts[0]

def crystal(base, tip, r, thin=.55, n=5, fat=(.3, 1.0), tipf=.0, bev=0.0, rot=0.0):
    base, tip = Vector(base), Vector(tip); v = tip - base
    pts = []
    for t, s in ((0.0, .6), (.42, 1.0), (.8, .58)):
        pts += ring_pts(base + v * t, v, r * thin * s, r * s, n, rot)
    pts.append(tip)
    return hull(pts, bev=bev, seg=1)

def cone_pts(base, tip, r, n=4):
    # griffe : lame aplatie (fine en largeur X, épaisse en hauteur) qui se termine en pointe
    v = (Vector(tip) - Vector(base)) * 1.25
    tip = Vector(base) + v
    return hull(ring_pts(base, v, r * .62, r, n, rot=math.pi / 4) + ring_pts(Vector(base) + v * .5, v, r * .42, r * .62, n, rot=math.pi / 4) + [Vector(tip)], bev=0)

def H(pts_w, thick=0.0, bev=0.0):
    """hull de points (px,py,w[,do]) ; w en m le long de X"""
    P = []
    for q in pts_w:
        do = q[3] if len(q) > 3 else 0.0
        P.append(Q(q[0], q[1], q[2], do))
    return hull(P, bev=bev, seg=1)

def sym(pts, do=0.0):
    out = []
    for (x, y, w) in pts:
        out.append((x, y, w, do))
        if w != 0: out.append((x, y, -w, do))
    return out

_mc = bpy.data.materials.new("mat_claw_cream"); _b = _mc.node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = hex_rgba("#E6D494"); _b.inputs["Roughness"].default_value = .7; M["claw_cream"] = _mc
D, B, I, C, GO, EY, VI, FA, MO, ST = ("body_dark", "body_blue", "chest_ice", "mane_cyan", "gold", "eye_gold",
                                      "paw_violet", "fang_cream", "mouth_red", "star_white")
M["gold"].node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = .25

def galaxy(mat, c1, c2, scale=2.2, dots=True):
    nt = mat.node_tree; b = nt.nodes["Principled BSDF"]
    geo = nt.nodes.new("ShaderNodeNewGeometry"); noi = nt.nodes.new("ShaderNodeTexNoise")
    noi.inputs["Scale"].default_value = scale; noi.inputs["Detail"].default_value = 1.0
    nt.links.new(geo.outputs["Position"], noi.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB"); ramp.color_ramp.elements[0].color = c1; ramp.color_ramp.elements[1].color = c2
    ramp.color_ramp.elements[0].position = .45; ramp.color_ramp.elements[1].position = .75
    nt.links.new(noi.outputs["Fac"], ramp.inputs["Fac"]); nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    if dots:
        vo = nt.nodes.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = 38
        nt.links.new(geo.outputs["Position"], vo.inputs["Vector"])
        r2 = nt.nodes.new("ShaderNodeValToRGB"); r2.color_ramp.elements[0].position = .0; r2.color_ramp.elements[1].position = .035
        r2.color_ramp.elements[0].color = (1, 1, 1, 1); r2.color_ramp.elements[1].color = (0, 0, 0, 1)
        nt.links.new(vo.outputs["Distance"], r2.inputs["Fac"])
        b.inputs["Emission Color"].default_value = (.8, .9, 1, 1)
        nt.links.new(r2.outputs["Color"], b.inputs["Emission Strength"])
galaxy(M["body_dark"], hex_rgba("#1C2060"), hex_rgba("#3A2284"))
galaxy(M["body_blue"], hex_rgba("#3238A8"), hex_rgba("#4A3CB4"), scale=1.6, dots=False)

# ======================================================================= TRONC : poitrail, ventre, croupe
torso = loft([Q(262, 440), Q(322, 470), Q(392, 510), Q(450, 556)], [MP(56), MP(74), MP(78), MP(62)], [MP(62), MP(92), MP(100), MP(78)], n=7, jit=.05)
make("torso", torso, D, mat_fn=lambda p, c: 1 if False else 0)
M_ = [Q(250, 484, 0), Q(446, 566, 0)]
make("chest", loft([Q(226, 450), Q(250, 495), Q(272, 540)], [MP(44), MP(54), MP(46)], [MP(42), MP(52), MP(42)], n=7), D, parent="torso")
make("nape", loft([Q(300, 320), Q(318, 380), Q(330, 450)], [MP(34), MP(40), MP(40)], [MP(40), MP(46), MP(44)], n=7), D, parent="torso")
make("belly", loft([Q(262, 560), Q(340, 585), Q(430, 596)], [MP(44), MP(50), MP(44)], [MP(34), MP(38), MP(34)], n=7), D, parent="torso")
make("rump", loft([Q(405, 545), Q(448, 575), Q(486, 596)], [MP(46), MP(56), MP(38)], [MP(56), MP(60), MP(34)], n=8, jit=.04), D, parent="torso")
make("flank_plate", H(sym([(318, 470, .34), (372, 486, .36), (392, 520, .3), (330, 520, .28)], do=-.05)), VI, parent="torso")
# bavette blanche glacée
bib = merge(
    H(sym([(206, 430, .11), (266, 422, .11), (274, 462, .13), (268, 500, .10), (204, 496, .10), (198, 452, .13)], do=-.1)),
    H(sym([(204, 494, .1), (232, 498, .1), (219, 524, .02)], do=-.12)),
    H(sym([(236, 496, .1), (266, 496, .1), (258, 508, .06), (247, 482, .1)], do=-.12)))
make("chest_bib", bib, I, parent="chest")

# ======================================================================= COU et TÊTE
make("neck", loft([Q(268, 456), Q(278, 410), Q(268, 365)], [MP(42), MP(36), MP(34)], [MP(46), MP(40), MP(40)], n=7), D, parent="torso")
head_pts = [(102, 358, .035), (106, 378, .04), (113, 342, .04), (160, 324, .075), (222, 298, .13), (270, 292, .16),
            (314, 296, .17), (322, 336, .17), (292, 372, .14), (245, 370, .11), (170, 381, .07)]
_zc = Q(200, 348).z
make("head", H(sym(head_pts)), (D, B), parent="neck", mat_fn=lambda p, c: 1 if (p.normal.z > .25 or c.z > _zc) else 0)
make("snout_ridge", H(sym([(110, 345, .045), (160, 323, .08), (222, 298, .10), (250, 293, .10), (230, 304, .11), (150, 336, .09)], do=0)), B, parent="head")
make("jaw", H(sym([(118, 410, .06), (128, 430, .055), (165, 436, .08), (215, 424, .10), (286, 402, .12), (292, 380, .12), (200, 404, .08)])), I, parent="neck")
make("mouth", H(sym([(122, 392, .05), (170, 372, .08), (246, 372, .10), (242, 394, .10), (170, 410, .07)])), MO, parent="head")
teeth_up = [cone_pts(Q(x, 377, s * (.05 + .0007 * (x - 106))), Q(x - 2, 377 + h, s * (.05 + .0007 * (x - 106))), MP(3.2), 4)
            for x, h in ((108, 20), (118, 24), (130, 18), (142, 22), (156, 16), (172, 14), (192, 12), (212, 11), (232, 10)) for s in (1, -1)]
make("fangs_up", merge(*teeth_up), FA, parent="head")
teeth_dn = [cone_pts(Q(x, 408 + (x - 118) * -.12, s * (.045 + .0007 * (x - 118))), Q(x, 408 + (x - 118) * -.12 - h, s * (.045 + .0007 * (x - 118))), MP(2.8), 4)
            for x, h in ((122, 16), (136, 20), (150, 14), (166, 14), (184, 11), (204, 9), (224, 8)) for s in (1, -1)]
make("fangs_low", merge(*teeth_dn), FA, parent="jaw")
make("gold_blade", H(sym([(208, 342, .17), (238, 352, .175), (262, 340, .175), (334, 306, .15), (268, 328, .18)]) ), GO, parent="head")
make("eye_head", H(sym([(210, 340, .15), (222, 327, .155), (242, 330, .16), (246, 346, .155), (228, 354, .15)], do=-.02)), EY, parent="head", smooth=False)
make("gold_cheek", H(sym([(264, 352, .18), (288, 346, .18), (292, 358, .18), (270, 366, .18)])), GO, parent="head")
make("ear_fin", H([(142, 310, .10), (160, 292, .11), (194, 282, .10), (172, 300, .09), (150, 302, .1)]), B, parent="head")
make("brow_crest", H(sym([(215, 297, .10), (232, 280, .10), (262, 270, .11), (272, 292, .12)])), B, parent="head")

# ======================================================================= CRINIÈRE de cristaux (tête, nuque, dos)
def cry(name, bpx, tpx, r, mat, do=0.0, wb=0.0, wt=0.0, thin=.55, parent="torso"):
    make(name, crystal(Q(bpx[0], bpx[1], wb, do), Q(tpx[0], tpx[1], wt, do), MP(r), thin=thin, n=5), mat, parent=parent)

mane = [
 ((330, 300), (442, 298), 30, C, -.10), ((330, 345), (430, 344), 26, C, -.12), ((322, 372), (398, 376), 24, C, -.10),
 ((312, 392), (386, 410), 18, C, -.12), ((300, 288), (392, 252), 24, C, -.05), ((284, 275), (314, 212), 24, C, .02),
 ((250, 280), (258, 224), 20, C, .05), ((228, 290), (210, 228), 18, B, .02), ((330, 330), (360, 285), 22, B, .08),
 ((300, 400), (350, 440), 20, C, -.10), ((330, 410), (415, 425), 18, I, -.10),
]
mane += [((320, 320), (428, 270), 26, C, .0), ((322, 360), (420, 318), 24, B, -.14), ((318, 380), (412, 395), 24, C, .05),
         ((330, 420), (395, 436), 22, C, -.15), ((290, 300), (350, 232), 24, C, .1), ((305, 330), (380, 262), 26, B, -.05)]
for i, (b, t, r, m, do) in enumerate(mane):
    cry("mane_%02d" % i, b, t, r * 1.25, m, do, wb=.04, wt=.12 if do < 0 else -.1, parent="neck")
back = [
 ((340, 430), (470, 456), 22, C, -.1), ((350, 445), (492, 470), 20, B, -.1), ((345, 415), (480, 420), 16, C, .1),
 ((380, 480), (505, 530), 16, C, -.1), ((400, 500), (510, 560), 14, B, -.05), ((345, 470), (440, 500), 18, VI, -.1),
 ((340, 545), (352, 600), 12, B, -.2), ((362, 548), (378, 600), 13, C, -.2), ((395, 540), (412, 592), 12, B, -.2),
 ((470, 580), (508, 592), 10, C, -.1), ((420, 505), (460, 470), 16, C, .1),
]
back += [((350, 440), (440, 410), 20, C, -.1), ((365, 450), (470, 438), 20, B, .1), ((380, 470), (490, 495), 20, C, -.15),
         ((395, 490), (500, 520), 18, B, .1), ((410, 510), (488, 550), 18, C, -.15), ((430, 530), (492, 570), 16, B, -.1),
         ((360, 470), (455, 468), 20, C, -.2), ((372, 500), (470, 520), 18, C, -.2), ((335, 450), (395, 505), 18, B, -.2)]
for i, (b, t, r, m, do) in enumerate(back):
    cry("back_%02d" % i, b, t, r * 1.2, m, do, wb=.05, wt=.1, parent="torso")
make("back_gold", H(sym([(372, 462, .16), (396, 438, .16), (424, 448, .16), (410, 466, .16)])), GO, parent="torso")

# ======================================================================= QUEUE en éventail + étoile
make("tail", loft([Q(470, 540), Q(490, 490), Q(508, 440)], [MP(18), MP(15), MP(14)], [MP(20), MP(17), MP(15)], n=6), D, parent="torso")
make("tail_ball", sphere((MP(36), MP(32), MP(34)), Q(560, 428, 0, -.2), seg=9, rings=6), B, parent="tail")
tail = [
 ((512, 372), (545, 297), 18, I, 0), ((520, 380), (578, 334), 24, B, -.05), ((530, 395), (598, 378), 22, C, -.1),
 ((540, 420), (588, 425), 18, C, -.1), ((545, 440), (588, 446), 16, B, 0), ((505, 380), (437, 395), 14, C, -.1),
 ((505, 370), (475, 357), 14, C, -.1), ((500, 390), (462, 330), 16, C, .1), ((510, 360), (520, 318), 20, C, .1),
 ((490, 420), (440, 372), 14, C, -.1),
]
for i, (b, t, r, m, do) in enumerate(tail):
    cry("tail_%02d" % i, b, t, r, m, do, wb=.0, wt=.05, parent="tail")
for nm, (b, t, r) in (("tail_gold_a", ((585, 326), (587, 325), 0)),):
    pass
make("tail_tip_gold_a", cone_pts(Q(572, 340, .05), Q(606, 331, .05), MP(14), 4), "claw_cream", parent="tail")
make("tail_tip_gold_b", cone_pts(Q(594, 378, .05), Q(622, 376, .05), MP(13), 4), "claw_cream", parent="tail")
make("tail_tip_gold_c", cone_pts(Q(582, 424, .05), Q(620, 431, .05), MP(14), 4), "claw_cream", parent="tail")
make("tail_tip_gold_d", cone_pts(Q(582, 440, .05), Q(596, 456, .05), MP(11), 4), "claw_cream", parent="tail")
star = [(517, 378), (528, 408), (555, 416), (528, 424), (519, 452), (508, 424), (480, 416), (506, 408)]
def dia(cx, cy, hx, hy, rot=0.0):
    c, s_ = math.cos(rot), math.sin(rot)
    pts = []
    for (dx, dy) in ((hx, 0), (-hx, 0), (0, hy), (0, -hy)):
        pts += [(cx + dx * c - dy * s_, cy + dx * s_ + dy * c, 0.0, -.25), (cx + dx * c - dy * s_, cy + dx * s_ + dy * c, .02, -.25)]
    return pts
make("tail_star", merge(H(dia(517, 415, 36, 8, .12)), H(dia(517, 415, 8, 38, .12)), H(dia(517, 415, 22, 4, .9)), H(dia(517, 415, 4, 22, .9))), ST, parent="tail", smooth=False)

# ======================================================================= JAMBES (violet, pieds + 3 griffes)
def decal2(name, target, poly_px, mat, parent=None, th=.012):
    """décor plat : polygone en pixels de la capture projeté sur la cible depuis la caméra"""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (x, y) in poly_px:
        loc, nor, _, _ = tree.ray_cast(CAMLOC, ray(x, y))
        if loc is None: print("décor hors cible", name, (x, y)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .004 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

def leg(nm, top, knee, ank, toe_base, toe_tips, r_top, r_ank, do, mid_extra=None):
    make(nm + "_leg", loft([Q(*top, 0, do), Q(*knee, 0, do), Q(*ank, 0, do)], [MP(r_top), MP(r_top * .85), MP(r_ank)], [MP(r_top * .9), MP(r_top * .8), MP(r_ank)], n=6, jit=.05), B, parent="torso")
    mid = ((ank[0] + toe_base[0]) / 2, (ank[1] + toe_base[1]) / 2 + 4)
    foot = loft([Q(ank[0], ank[1] - 8, 0, do), Q(mid[0], mid[1], 0, do), Q(toe_base[0] - 2, toe_base[1] + 7, 0, do)],
                [MP(r_ank * 1.1), MP(r_ank * 1.3), MP(r_ank * 1.15)], [MP(r_ank * .8), MP(r_ank * .75), MP(r_ank * .5)], n=6)
    make(nm + "_foot", foot, VI, parent=nm + "_leg")
    toes = [H([(bx - 9, by - 10, -.05, do), (bx + 9, by - 10, -.05, do), (bx - 9, by - 10, .05, do), (bx + 9, by - 10, .05, do),
               (bx - 6, by + 4, -.04, do), (bx + 6, by + 4, -.04, do), (bx - 6, by + 4, .04, do), (bx + 6, by + 4, .04, do)]) for (bx, by), _ in toe_tips]
    make(nm + "_toes", merge(*toes), VI, parent=nm + "_foot")
    cl = [cone_pts(Q(bx, by, 0, do), Q(tx, ty, 0, do), MP(11.5), 4) for (bx, by), (tx, ty) in toe_tips]
    make(nm + "_claws", merge(*cl), "claw_cream", parent=nm + "_foot")
leg("legA", (310, 586), (294, 626), (272, 662), (246, 690),
    [((230, 679), (222, 699)), ((248, 686), (240, 708)), ((266, 692), (260, 710))], 31, 22, dA - dep(250))
leg("legB", (472, 588), (466, 640), (452, 698), (440, 722),
    [((410, 722), (400, 745)), ((430, 728), (422, 747)), ((456, 730), (452, 753))], 31, 24, dB - dep(440))

def arm(nm, sh, wr, r0, r1, claws, do, hand_end):
    make(nm + "_arm", loft([Q(*sh, 0, do), Q(*wr, 0, do)], [MP(r0), MP(r1)], [MP(r0 * .8), MP(r1 * .8)], n=6), B, parent="torso")
    make(nm + "_hand", loft([Q(wr[0], wr[1], 0, do), Q(*hand_end, 0, do)], [MP(r1 * 1.05), MP(r1 * .9)], [MP(r1 * .8), MP(r1 * .6)], n=6), VI, parent=nm + "_arm")
    cl = [cone_pts(Q(bx, by, 0, do), Q(tx, ty, 0, do), MP(11), 4) for (bx, by), (tx, ty) in claws]
    make(nm + "_claws", merge(*cl), "claw_cream", parent=nm + "_hand")
arm("armF", (222, 520), (172, 526), 18, 13, [((144, 540), (138, 577)), ((162, 541), (154, 583)), ((180, 548), (174, 583))], +.35, (158, 536))
arm("armN", (405, 518), (300, 548), 20, 13, [((274, 566), (264, 601)), ((292, 566), (288, 601))], -.35, (284, 560))

decal2("legA_panel", "legA_leg", [(268, 628), (296, 626), (302, 662), (272, 664)], VI, parent="legA_leg", th=.01)
decal2("legB_panel", "legB_leg", [(443, 660), (468, 656), (472, 696), (447, 700)], VI, parent="legB_leg", th=.01)
decal2("armN_panel", "armN_arm", [(340, 520), (378, 515), (372, 530), (338, 534)], VI, parent="armN_arm", th=.01)

# ======================================================================= parentage (matrices à jour d'abord)
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
# pieds sur z=0 : on remonte tout le monde (la caméra suit)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
for name, (ob, par) in OBJ.items():
    if not par: ob.location.z -= zmin
CAMLOC = CAMLOC + Vector((0, 0, -zmin))
bpy.context.view_layer.update()
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
print("objets:", len(meshes), "triangles:", tris, "zmin avant:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "loup_etoile_bleu.blend"))

# ======================================================================= rendus
CAP = dict(res=(W_, H_), fov=FOV, pitch=PITCH, yaw=YAW, shift=(0, 0))
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.60, 0.72, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.35
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.30, 0.55, 0.78, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=300); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 160
chk.inputs["Color1"].default_value = (.13, .14, .22, 1); chk.inputs["Color2"].default_value = (.16, .17, .26, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.0; sun.color = (1.0, .95, .9); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = Vector((-.5, -.55, -.67)).to_track_quat("-Z", "Y").to_euler()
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
    cam.clip_end = 1000
    co = bpy.data.objects.new("cam_capture", cam); scene.collection.objects.link(co)
    co.location = CAMLOC; co.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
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
