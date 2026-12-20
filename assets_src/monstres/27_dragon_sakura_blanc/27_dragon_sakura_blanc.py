# Dragon sakura blanc (27) - modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 27_dragon_sakura_blanc.py -- <dossier_fiche> <dossier_sortie> [vues]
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
coll = bpy.data.collections.new("monster_27_dragon_sakura_blanc")
scene.collection.children.link(coll)

def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .75, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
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
    if junk: bmesh.ops.delete(bm, geom=junk, context="VERTS")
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

# ======================================================================= caméra de la capture (640x950)
# FOV vertical 40 deg, horizon à y=158 px => pitch 13.65 deg ; yaw 30 deg (le dragon regarde vers la gauche de l'image)
CAP = dict(res=(640, 950), fov=40, dist=4.49, height=2.21, pitch=13.65, yaw=30.0, shift=(-0.023, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
CAP["R"] = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()
CAP_F = (CAP["res"][1] / 2) / math.tan(math.radians(CAP["fov"] / 2))
CAP_CX = CAP["res"][0] / 2 - CAP["shift"][0] * CAP["res"][1]
CAP_CY = CAP["res"][1] / 2 + CAP["shift"][1] * CAP["res"][1]

def ray(px, py):
    return (CAP["R"] @ Vector(((px - CAP_CX) / CAP_F, -(py - CAP_CY) / CAP_F, -1))).normalized()

def P(px, py, ax, val):
    """Point 3D vu au pixel (px,py) de la capture, sur le plan monde {axe ax ('x','y','z') = val}."""
    i = "xyz".index(ax); d = ray(px, py); o = CAP["loc"]
    t = (val - o[i]) / d[i]
    return o + d * t

def vein_dummy(): pass

# ======================================================================= outils supplémentaires
def ico_e(center, radii, sub=2, R=None):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bmesh.ops.scale(bm, vec=Vector(radii), verts=bm.verts)
    return place(bm, center, R)

def ico_seg(a, b, rw, rd, sub=2, up=Vector((0, 0, 1))):
    """Ovoïde facetté tendu de a à b (rayons rw, rd perpendiculaires)."""
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bmesh.ops.scale(bm, vec=Vector((rw, rd, L / 2)), verts=bm.verts)
    return place(bm, (a + b) / 2, frame(a, b, up))

def cone_seg(a, b, r, n=5, bev=0.0):
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=0.004, depth=L)
    bmesh.ops.translate(bm, vec=(0, 0, L / 2), verts=bm.verts)
    chamfer(bm, bev, 1)
    return place(bm, a, frame(a, b))

def decal_px(name, target, poly_px, mat, parent=None, th=.012):
    tree = BVH[target]; pts = []; nsum = Vector()
    for (px, py) in poly_px:
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], ray(px, py))
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .002 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

def petal(poly_px, y_base, y_tip, hub_px, thick=.07, ridge=.05, mid_px=None):
    """Pétale-gemme facetté : contour en pixels (capture), profondeur y_base au moyeu -> y_tip aux pointes."""
    hx, hy = hub_px; pts = []
    dmax = max(math.hypot(px - hx, py - hy) for px, py in poly_px)
    for px, py in poly_px:
        t = min(1, math.hypot(px - hx, py - hy) / dmax)
        y = y_base + (y_tip - y_base) * t
        pts.append(P(px, py, "y", y))
    cx = sum(p.x for p in pts) / len(pts); cy = sum(p.y for p in pts) / len(pts); cz = sum(p.z for p in pts) / len(pts)
    if mid_px:
        c = P(mid_px[0], mid_px[1], "y", y_base + (y_tip - y_base) * .5)
    else:
        c = Vector((cx, cy, cz))
    front = [p + Vector((0, -ridge * .3, 0)) for p in pts]
    back = [p + Vector((0, thick, 0)) for p in pts]
    return hull(front + back + [c + Vector((0, -ridge, 0))], bev=0)

# ======================================================================= MODÈLE (pose lue en pixels sur la capture)
WB, WS, BP, PP, PH, CB, ER, MR = ("white_body", "white_shade", "belly_pink", "petal_pink", "petal_hot", "claw_brown", "eye_red", "mouth_red")

def limb(path, radii, n=6, bev=.012, rot=0.0):
    """Membre facetté : anneaux à n côtés le long de `path` (rayons (rx,ry) par point), enveloppe convexe."""
    pts = []; path = [Vector(p) for p in path]
    for i, c in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((0, 1, 0))
        x = up.cross(t).normalized(); y = t.cross(x)
        rx, ry = radii[i]
        for k in range(n):
            a = 2 * math.pi * (k + rot) / n
            pts.append(c + x * rx * math.cos(a) + y * ry * math.sin(a))
    return hull(pts, bev=bev, seg=1)

def lerp3(a, b, t): return Vector(a).lerp(Vector(b), t)

# ----- tronc (plan médian x=0) : poitrail, ventre rose en V, bassin
chest = P(335, 440, "y", 0.02); pelc = P(405, 500, "y", .22); belc = P(312, 490, "y", -.17)
make("torso", ico_e(chest, (.23, .25, .31), sub=2), WB, smooth=False)
make("belly", ico_e(belc + Vector((0, 0, 0)), (.16, .17, .25), sub=1, R=eul(0, 0, 0)), BP, parent="torso", smooth=False)
make("pelvis", ico_e(pelc, (.20, .22, .20), sub=2), WB, parent="torso", smooth=False)
make("tail", cone_seg(pelc + Vector((0, .15, -.02)), pelc + Vector((0, .45, -.22)), .09), WB, parent="pelvis", smooth=False)

# ----- cou et tête (plan médian x=0)
nb, nt = P(335, 425, "y", -.04), P(322, 262, "y", -.2)
make("neck", limb([nb, lerp3(nb, nt, .5), nt], [(.15, .15), (.125, .125), (.11, .11)], n=7), WB, parent="torso", smooth=False)
hc = P(318, 232, "y", -.3)
hx, hy, hz = hc
head_pts = [(0, -.34, -.02), (.05, -.32, .02), (-.05, -.32, .02), (.05, -.30, -.06), (-.05, -.30, -.06),
            (.12, -.08, .07), (-.12, -.08, .07), (.11, -.06, -.09), (-.11, -.06, -.09),
            (.12, .13, .05), (-.12, .13, .05), (.09, .15, -.09), (-.09, .15, -.09), (0, .2, -.01),
            (0, -.02, .13), (0, .11, .12), (0, -.18, .08), (0, -.2, -.10)]
K = 1.3
make("head", hull([(hx + a*K, hy + b*K, hz + c*K) for a, b, c in head_pts], bev=.012, seg=1), WB, parent="neck", smooth=False)
make("jaw", hull([(hx + a*K, hy + b*K, hz + c*K) for a, b, c in
                  [(0, -.30, -.07), (.07, -.25, -.08), (-.07, -.25, -.08), (.08, -.02, -.13), (-.08, -.02, -.13), (0, -.27, -.11), (0, -.02, -.16)]], bev=.008, seg=1), WS, parent="head", smooth=False)
for s, nm in ((1, "crest_horn.R"), (-1, "crest_horn.L")):
    make(nm, ico_e((hx + s * .07, hy + .10, hz + .17), (.045, .04, .07), sub=1), WB, parent="head", smooth=False)
cb = hc + Vector((0, .04, .12)); cm = hc + Vector((0, .16, .20)); ct = hc + Vector((0, .30, .17))
make("crest_mid", hull([cb + Vector((a, b, c)) for a, b, c in ((.045, 0, -.03), (-.045, 0, -.03), (0, .02, .05), (0, -.08, .0))] +
                       [cm + Vector((a, b, c)) for a, b, c in ((.03, 0, -.03), (-.03, 0, -.03), (0, 0, .045))] +
                       [ct], bev=0), WB, parent="head", smooth=False)
decal_px("eye.R", "head", [(295, 223), (305, 213), (337, 200), (346, 204), (320, 219), (300, 227)], ER, parent="head")

# ----- bras (plans x = +-0.30)
arms = {
    -1: dict(sh=(245, 405), el=(240, 465), wr=(258, 506), cl=(263, 530)),
    1: dict(sh=(362, 402), el=(372, 445), wr=(312, 505), cl=(308, 530)),
}
for s, a in arms.items():
    k = "L" if s < 0 else "R"; X = s * .30
    sh, el, wr, clw = (P(*a[q], "y", yy) for q, yy in (("sh", -.02), ("el", -.12), ("wr", -.25), ("cl", -.29)))
    make("shoulder_ball." + k, ico_e(sh, (.14, .14, .15), sub=1), WB, parent="torso", smooth=False)
    make("fl_arm." + k, limb([sh, lerp3(sh, el, .5), el], [(.115, .12), (.105, .11), (.10, .105)]), WB, parent="shoulder_ball." + k, smooth=False)
    make("fl_forearm." + k, limb([el, lerp3(el, wr, .5), wr], [(.10, .105), (.098, .10), (.085, .085)]), WB, parent="fl_arm." + k, smooth=False)
    d = (clw - wr).normalized()
    make("fl_paw." + k, ico_e(wr + d * .02, (.09, .09, .095), sub=1), WB, parent="fl_forearm." + k, smooth=False)
    cl = [cone_seg(wr + Vector((o, 0, 0)) + d * .05, wr + Vector((o, 0, 0)) + d * .15, .045, n=5) for o in (-.04, .04)]
    make("fl_claws." + k, merge(*cl), CB, parent="fl_paw." + k, smooth=False)

# ----- jambes (plans x = +-0.30)
legs = {
    -1: dict(hip=(292, 528), kn=(322, 612), an=(307, 700), heel=(290, 718), tb=(268, 738),
             tips=((217, 758), (237, 777), (278, 778)), bases=((243, 733), (263, 742), (287, 747))),
    1: dict(hip=(400, 512), kn=(425, 612), an=(420, 728), heel=(402, 742), tb=(385, 756),
            tips=((360, 793), (400, 802), (450, 797)), bases=((373, 753), (407, 762), (440, 758))),
}
for s, a in legs.items():
    k = "L" if s < 0 else "R"; X = s * .30
    hip, kn, an, heel, tb = (P(*a[q], "y", yy) for q, yy in (("hip", .15), ("kn", .06), ("an", .02), ("heel", .04), ("tb", -.1)))
    make("rl_thigh." + k, limb([hip, lerp3(hip, kn, .45), kn], [(.17, .18), (.19, .20), (.125, .13)], n=7), WB, parent="pelvis", smooth=False)
    k0 = kn - (kn - an).normalized() * .04
    make("rl_shin." + k, limb([k0, lerp3(k0, an, .4), an], [(.115, .115), (.10, .105), (.085, .09)]), WB, parent="rl_thigh." + k, smooth=False)
    make("rl_foot." + k, hull([an + Vector((o, 0, 0.0)) for o in (-.08, .08)] +
                              [heel + Vector((o, .0, .0)) for o in (-.09, .09)] +
                              [tb + Vector((o, 0, 0.04)) for o in (-.19, .19)] + [tb + Vector((o, -.05, -.02)) for o in (-.17, .17)] +
                              [heel + Vector((o, 0, -.04)) for o in (-.07, .07)], bev=.015, seg=1), WB, parent="rl_shin." + k, smooth=False)
    cl = []; kn_ = []
    for i, off in enumerate((-.095, 0, .095)):
        tp = P(*a["tips"][i], "y", -.34); bs = P(*a["bases"][i], "y", -.16)
        cl.append(cone_seg(bs - (tp - bs).normalized() * .03, bs + (tp - bs) * .86, .085, n=6, bev=.01))
        kn_.append(ico_e(bs, (.08, .085, .075), sub=1))
    make("rl_claws." + k, merge(*cl), CB, parent="rl_foot." + k, smooth=False)
    make("rl_knuckles." + k, merge(*kn_), WB, parent="rl_foot." + k, smooth=False)

# ----- éventail de pétales (moyeu rose vif + 6 pétales)
HUB = (433, 385); hubc = P(430, 408, "y", .42)
segs = []
for i in range(6):
    a0 = math.radians(8 + i * 27); a1 = math.radians(8 + (i + 1) * 27)
    pts = []
    for ang in (a0, a1):
        for r in (.12, .27):
            for dy in (0, .10):
                pts.append(Vector((hubc.x + r * math.cos(ang), hubc.y + dy + (.03 if r > .15 else 0), hubc.z + r * math.sin(ang))))
    segs.append(hull(pts, bev=.006, seg=1))
make("hub_disc", merge(*segs), PH, parent="torso", smooth=False)
PET = {
    "petal_L1": [(172, 312), (185, 296), (245, 273), (292, 285), (300, 375), (225, 382), (400, 385)],
    "petal_L2": [(233, 183), (300, 176), (345, 200), (380, 300), (300, 335), (255, 300), (433, 385)],
    "petal_C1": [(345, 150), (440, 145), (440, 300), (433, 385), (380, 330)],
    "petal_C2": [(440, 145), (510, 150), (512, 235), (470, 300), (433, 385)],
    "petal_R1": [(478, 218), (617, 187), (605, 285), (520, 330), (455, 350)],
    "petal_R2": [(460, 362), (600, 283), (645, 283), (648, 395), (530, 418), (495, 410)],
}
for nm, poly in PET.items():
    make(nm, petal(poly, .50, .44, HUB), PP, parent="hub_disc", smooth=False)

# ----- pétales flottants
def flat_petal(name, poly, ax, val, th):
    pts = [P(px, py, ax, val) for px, py in poly]
    n = Vector((0, 1, 0)) if ax == "y" else Vector((0, 0, 1))
    make(name, hull([p for p in pts] + [p + n * th for p in pts], bev=0), PP, parent="torso", smooth=False)
flat_petal("petal_float_a", [(75, 396), (95, 368), (135, 356), (152, 358), (128, 388), (95, 408)], "y", -.3, .03)
flat_petal("petal_float_b", [(145, 685), (185, 665), (255, 650), (262, 657), (232, 677), (190, 689)], "z", .08, .03)

# pieds exactement à z=0 : on descend tout le monstre et la caméra de la même hauteur (image inchangée)
_zmin = min((o.location + v.co).z for o, _ in OBJ.values() for v in o.data.vertices)
for o, _ in OBJ.values(): o.location.z -= _zmin
CAP["loc"].z -= _zmin
# ======================================================================= parentage (matrices à jour d'abord)
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
for o in coll.objects:
    if o.name in ("torso","pelvis","head","rl_foot.L","rl_foot.R","fl_paw.L","fl_paw.R"): print(o.name, tuple(round(x,2) for x in o.matrix_world.translation))
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "dragon_sakura_blanc.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.95, 0.93, 0.95, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.8
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.62, 0.80, 0.88, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 240
chk.inputs["Color1"].default_value = (.075, .085, .13, 1); chk.inputs["Color2"].default_value = (.095, .105, .16, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 4.5; sun.color = (1.0, .95, .93); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = Vector((.55, .6, -.75)).to_track_quat("-Z", "Y").to_euler()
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
