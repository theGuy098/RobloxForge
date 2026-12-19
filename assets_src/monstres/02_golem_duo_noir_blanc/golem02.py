# Golem 02 (moitié noir / moitié blanc) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python golem02.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_02_golem_duo_noir_blanc")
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

# ======================================================================= caméra de la capture
# Cadrage déduit de reference.jpg (640x950) : FOV vertical ~70° (caméra Roblox), horizon à y=260 px,
# caméra à hauteur de tête, légèrement décalée côté blanc (+X).
CAP = dict(res=(640, 950), fov=40, dist=5.7, height=2.05, pitch=9.4, yaw=12.0, shift=(-0.065, -0.009))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

def cap_dir_to(p):
    return (Vector(p) - CAP["loc"]).normalized()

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

D, W = "dark_body", "white_body"
DS, WS = "dark_shade", "white_shade"

# ======================================================================= TRONC : roue/disque épais coupé en deux
TZ = 1.23            # centre du disque
FRONT = -0.30        # face avant du disque
drum = cyl_y(.44, .44, FRONT, .16, 0, TZ, n=32, bev=.075, seg=3)
back = sphere((.42, .27, .41), (0, .16, TZ + .01), seg=20, rings=12)
make("torso", merge(drum, back), (D, W), split=True)
# gradins concentriques de la face avant
make("torso_rim_outer", annulus_y(.34, .425, FRONT - .025, FRONT + .03, 0, TZ, n=32, bev=.012), (D, W), split=True, parent="torso")
make("torso_rim_inner", annulus_y(.255, .31, FRONT - .05, FRONT + .03, 0, TZ, n=32, bev=.012), (DS, WS), split=True, parent="torso")

# ======================================================================= ŒIL : entonnoir doré rayonnant, lèvre lumineuse, pupille
def funnel(r0, r1, y0, y1, n=28):
    bm = bmesh.new()
    A = [bm.verts.new((r0 * math.cos(2 * math.pi * i / n), y0, TZ + r0 * math.sin(2 * math.pi * i / n))) for i in range(n)]
    B = [bm.verts.new((r1 * math.cos(2 * math.pi * (i + .5) / n), y1, TZ + r1 * math.sin(2 * math.pi * (i + .5) / n))) for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((A[i], A[j], B[i]))
        bm.faces.new((A[j], B[j], B[i]))
    # fond (épaisseur) pour un volume fermé visuellement
    return bm
fun = funnel(.25, .18, FRONT - .05, FRONT + .01)
make("eye_funnel", fun, ("gold", "vein_orange"), parent="torso_rim_inner", smooth=False,
     mat_fn=lambda p, c: 0 if (p.index // 2) % 3 else 1)
make("eye_lip", torus_y(.186, .02, 0, FRONT - .005, TZ, n=28, m=8), "eye_yellow", parent="eye_funnel")
make("eye_pupil", cyl_y(.182, .182, FRONT + .0, FRONT + .04, 0, TZ, n=28), "ring_black", parent="eye_funnel", smooth=False)
for s, nm in ((-1, "eye_clamp_dark"), (1, "eye_clamp_white")):
    make(nm, block((.085, .06, .065), (s * .215, FRONT - .025, TZ), bev=.01), "white_shade", parent="eye_funnel")

# ======================================================================= BASSIN sous le disque
make("hip_plate", block((.86, .50, .13), (0.0, -.02, .905), bev=.035, seg=2, bottom=(.94, .94)), (D, W), split=True, parent="torso")
make("waist", block((.44, .34, .14), (0, .02, .79), bev=.04, seg=2, taper=(1.1, 1.1)), (D, W), split=True, parent="hip_plate")

# ======================================================================= JAMBES trapues : cuisse étroite, botte, rebord de cheville, orteils hauts
LX = .32
for s, body, shade in ((-1, D, DS), (1, W, WS)):
    k = "dark" if s < 0 else "white"; x = s * LX; oy = .06 if s < 0 else -.12
    bt = .72 if s < 0 else .66                       # haut de botte (la cuisse blanche se voit plus)
    make("thigh_" + k, block((.19, .23, .86 - bt + .06), (x - s * .02, oy + .01, (.86 + bt - .06) / 2), bev=.05, seg=2, taper=(1.12, 1.1)), body, parent="waist")
    make("boot_" + k, block((.49, .49, bt - .36), (x, oy - .02, (bt + .36) / 2), bev=.055, seg=1, taper=(.95, .95)), body, parent="thigh_" + k)
    make("ankle_" + k, block((.515, .51, .10), (x, oy - .025, .315), bev=.025, seg=1), body, parent="boot_" + k)
    make("heel_" + k, block((.54, .40, .25), (x, oy + .07, .125), bev=.04, seg=1), shade, parent="ankle_" + k)
    toes = [block((.165, .22, .25), (x + dx, oy - .14, .125), bev=.03, seg=1, taper=(.93, .8), shear=(0, .03))
            for dx in (-.175, 0, .175)]
    toes.append(block((.11, .22, .22), (x + s * .295, oy - .09, .11), bev=.028, seg=1, taper=(.9, .75)))
    make("toes_" + k, merge(*toes), shade, parent="heel_" + k)

# ======================================================================= PLAQUES D'ÉPAULES dorées
for s, nm in ((-1, "shoulder_plate_dark"), (1, "shoulder_plate_white")):
    pl = block((.70, .40, .15), (s * .56, .05, 1.545), bev=.035, seg=2, bottom=(.98, .96))
    make(nm, pl, "gold", parent="torso")

# ======================================================================= BRAS NOIR : bloc d'épaule, bande, gros gantelet ovoïde, main en moufle
make("shoulder_dark", sphere((.17, .18, .17), (-.43, .05, 1.40)), D, parent="torso")
make("arm_up_dark", block((.37, .35, .30), (-.565, .03, 1.325), bev=.04, seg=2, bottom=(.94, .94)), D, parent="shoulder_dark")
make("arm_band_dark", block((.40, .38, .07), (-.565, .02, 1.165), bev=.025, seg=1), D, parent="arm_up_dark")
ed, wd = Vector((-.52, .0, 1.11)), Vector((-.96, -.10, .855))
ud = (wd - ed).normalized()
make("forearm_dark", ovoid(ed - ud * .10, wd + ud * .07, .235, .22), D, parent="arm_band_dark")
make("cuff_dark", ring_on(wd, ud, .16, .205, .05), "gold", parent="forearm_dark")
hand_dir = Vector((-.60, -.20, -.78)).normalized()
lat_d = hand_dir.cross(Vector((.15, 1, .1))).normalized()       # axe d'empilement des doigts
palm_a = wd - ud * .01; palm_b = palm_a + hand_dir * .13
make("hand_dark", ovoid(palm_a, palm_b + hand_dir * .03, .17, .12, roll_axis=lat_d), DS, parent="cuff_dark")
fingers = []
for i, off in enumerate((-.135, -.045, .045, .135)):
    base = palm_b + lat_d * off - hand_dir * .06
    d1 = (hand_dir + lat_d * off * .25).normalized()
    curl = (d1 + Vector((.0, -.25, -.12)) * (.6 + .25 * i)).normalized()
    L1 = (.15, .15, .14, .12)[i]
    k1 = base + d1 * L1
    fingers.append(segment(base, k1, .098, .12, taper=(.97, .95), bev=.045, seg=2, up=lat_d.cross(d1)))
    fingers.append(segment(k1 - d1 * .035, k1 + curl * .09, .094, .112, taper=(.82, .82), bev=.044, seg=2, up=lat_d.cross(d1)))
make("fingers_dark", merge(*fingers), DS, parent="hand_dark")

# ======================================================================= BRAS BLANC : bloc d'épaule, tablette, gantelet ovoïde, poing fermé
make("shoulder_white", sphere((.17, .18, .17), (.43, .05, 1.40)), W, parent="torso")
make("arm_up_white", block((.36, .36, .20), (.65, .03, 1.37), bev=.04, seg=2, bottom=(.95, .95)), W, parent="shoulder_white")
make("arm_shelf_white", block((.46, .40, .075), (.64, .0, 1.235), bev=.025, seg=1), W, parent="arm_up_white")
ew, ww = Vector((.65, .0, 1.19)), Vector((.82, -.12, .89))
uw = (ww - ew).normalized()
make("forearm_white", ovoid(ew - uw * .03, ww + uw * .02, .225, .21), W, parent="arm_shelf_white")
make("cuff_white", ring_on(ww + uw * .01, uw, .15, .23, .11, bev=.015), "gold", parent="forearm_white")
fist_c = ww + uw * .15
fwd = Vector((.72, -.68, -.05)).normalized()
latw = Vector((0, 0, 1)).cross(fwd).normalized()
upw = latw.cross(fwd).normalized()
if upw.z < 0: upw = -upw
Rf = Matrix((latw, fwd, upw)).transposed()
make("hand_white", place(block((.34, .30, .40), bev=.09, seg=3), fist_c, Rf), WS, parent="cuff_white")
rolls = []
for i, dz in enumerate((.13, .045, -.04, -.125)):
    b = block((.34, .16, .095), bev=.044, seg=3)
    rolls.append(place(b, fist_c + fwd * .135 + upw * dz + latw * (.008 * i), Rf))
th = block((.27, .12, .11), bev=.05, seg=3)
rolls.append(place(th, fist_c + fwd * .07 + upw * .2 - latw * .02, Rf @ eul(0, 10, 0)))
make("fingers_white", merge(*rolls), WS, parent="hand_white")

# ======================================================================= TÊTE : masque-bouclier en V devant le haut du disque, crête en marches
YF = -0.43           # arête avant du masque
mask = hull([(0, YF + .03, 1.43), (-.07, YF + .05, 1.51), (.08, YF + .05, 1.51),
             (-.135, YF + .07, 1.63), (.165, YF + .07, 1.63), (-.14, YF + .06, 1.80), (.175, YF + .06, 1.80),
             (0, YF, 1.66), (0, YF, 1.80),
             (-.13, YF + .30, 1.55), (.16, YF + .30, 1.55), (-.13, YF + .30, 1.80), (.17, YF + .30, 1.80), (0, YF + .30, 1.47)],
            bev=.012, seg=1)
make("head", mask, (D, W), split=True, parent="torso")
# joue/oreille côté noir (facette qui porte l'œil jaune)
make("head_cheek_dark", hull([(-.14, YF + .06, 1.62), (-.165, YF + .10, 1.64), (-.15, YF + .06, 1.79), (-.17, YF + .10, 1.78),
                              (-.12, YF + .28, 1.62), (-.15, YF + .28, 1.79), (-.11, YF + .05, 1.63), (-.12, YF + .05, 1.79)], bev=.006, seg=1),
     D, parent="head")
# crête : rainure de sourcil (bloc en retrait), bloc bas, encoche, bloc haut incliné
make("crest_base", hull([(-.12, YF + .075, 1.80), (.16, YF + .075, 1.80), (-.12, YF + .28, 1.80), (.16, YF + .28, 1.80),
                         (-.12, YF + .075, 1.825), (.16, YF + .075, 1.825), (-.12, YF + .28, 1.825), (.16, YF + .28, 1.825)]),
     (DS, WS), split=True, parent="head")
make("crest_white", merge(
    hull([(0, YF + .045, 1.825), (.175, YF + .06, 1.825), (0, YF + .28, 1.825), (.175, YF + .28, 1.825),
          (0, YF + .045, 1.885), (.175, YF + .06, 1.885), (0, YF + .28, 1.885), (.175, YF + .28, 1.885)], bev=.01, seg=1),
    hull([(0, YF + .045, 1.88), (.115, YF + .055, 1.88), (0, YF + .27, 1.88), (.115, YF + .27, 1.88),
          (0, YF + .045, 1.912), (.115, YF + .055, 1.912), (0, YF + .27, 1.912), (.115, YF + .27, 1.912)]),
    hull([(0, YF + .045, 1.91), (.16, YF + .065, 1.91), (0, YF + .27, 1.91), (.16, YF + .27, 1.91),
          (0, YF + .045, 2.0), (.16, YF + .065, 1.962), (0, YF + .27, 1.995), (.16, YF + .27, 1.96)], bev=.01, seg=1)),
    W, parent="crest_base")
make("crest_dark", hull([(-.001, YF + .07, 1.825), (-.105, YF + .09, 1.825), (-.001, YF + .27, 1.825), (-.105, YF + .27, 1.825),
                         (-.001, YF + .07, 1.975), (-.055, YF + .08, 1.975), (-.105, YF + .09, 1.93),
                         (-.001, YF + .27, 1.97), (-.105, YF + .27, 1.925)], bev=.008, seg=1), D, parent="crest_base")
# yeux : fente jaune en parallélogramme sur la joue noire, lame cyan pointue en biais
decal("eye_dark", "head", [(-.152, 1.655), (-.108, 1.655), (-.092, 1.738), (-.136, 1.738)], "eye_yellow", parent="head")
decal("eye_socket_white", "head", [(.005, 1.625), (.10, 1.65), (.175, 1.765), (.085, 1.735), (.025, 1.68)], "white_shade", parent="head", th=.006)
decal("eye_white", "head", [(.018, 1.638), (.10, 1.668), (.172, 1.758), (.09, 1.722), (.035, 1.672)], "vein_cyan", parent="head", th=.011)

# ======================================================================= VEINES (continues épaule -> poignet, cuisse -> cheville)
def along(a, b, offs, perp):
    a, b = Vector(a), Vector(b); n = len(offs) - 1
    return [a.lerp(b, i / n) + Vector(perp) * o for i, o in enumerate(offs)]

vein("vein_arm_dark", "arm_up_dark", [(-.53, 0, 1.475), (-.535, 0, 1.40), (-.525, 0, 1.33), (-.535, 0, 1.25)], "vein_orange")
vein("vein_arm_dark_b", "arm_up_dark", [(-.62, 0, 1.46), (-.615, 0, 1.36), (-.60, 0, 1.33)], "vein_orange", w=.014)
vein("vein_band_dark", "arm_band_dark", [(-.535, 0, 1.20), (-.545, 0, 1.13)], "vein_orange")
pd = Vector((ud.z, 0, -ud.x)).normalized()
vein("vein_forearm_dark", "forearm_dark", along(ed + ud * .03, wd - ud * .03, (.0, .03, -.005, .025, -.02, .01, -.01), pd), "vein_orange")
vein("vein_forearm_dark_b", "forearm_dark", along(ed + ud * .25, ed + ud * .33, (-.005, -.05, -.06), pd), "vein_orange", w=.014)
vein("vein_waist_dark", "waist", [(-.15, 0, .86), (-.17, 0, .80), (-.16, 0, .74)], "vein_orange")
vein("vein_thigh_dark", "thigh_dark", [(-.25, 0, .82), (-.27, 0, .76), (-.255, 0, .70)], "vein_orange")
vein("vein_boot_dark", "boot_dark", [(-.255, 0, .695), (-.28, 0, .64), (-.26, 0, .58), (-.29, 0, .51), (-.275, 0, .44), (-.28, 0, .375)], "vein_orange")
vein("vein_boot_dark_b", "boot_dark", [(-.28, 0, .58), (-.31, 0, .53), (-.31, 0, .49)], "vein_orange", w=.014)
vein("vein_arm_white", "arm_up_white", [(.56, 0, 1.47), (.555, 0, 1.40), (.58, 0, 1.33), (.585, 0, 1.28)], "vein_cyan")
vein("vein_arm_white_b", "arm_up_white", [(.61, 0, 1.47), (.62, 0, 1.42), (.615, 0, 1.38)], "vein_cyan", w=.014)
vein("vein_arm_white_c", "arm_up_white", [(.79, 0, 1.47), (.80, 0, 1.40), (.795, 0, 1.33)], "vein_cyan", w=.016)
vein("vein_shelf_white", "arm_shelf_white", [(.59, 0, 1.27), (.61, 0, 1.20)], "vein_cyan")
pw = Vector((-uw.z, 0, uw.x)).normalized()
vein("vein_forearm_white", "forearm_white", along(ew + uw * .03, ww - uw * .04, (.0, .03, .0, .035, .01, .03), pw), "vein_cyan")
vein("vein_forearm_white_b", "forearm_white", along(ew + uw * .1, ww - uw * .08, (.1, .12, .1, .11), pw), "vein_cyan", w=.016)
vein("vein_thigh_white", "thigh_white", [(.25, 0, .84), (.255, 0, .76), (.25, 0, .68)], "vein_cyan")
vein("vein_boot_white", "boot_white", [(.25, 0, .63), (.26, 0, .58), (.285, 0, .53), (.27, 0, .47), (.29, 0, .42), (.285, 0, .375)], "vein_cyan")
vein("vein_boot_white_b", "boot_white", [(.285, 0, .53), (.32, 0, .49), (.325, 0, .45)], "vein_cyan", w=.014)
vein("vein_boot_white_c", "boot_white", [(.45, 0, .56), (.455, 0, .49), (.45, 0, .43)], "vein_cyan", w=.014)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "golem_02.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.86, 0.80, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.6
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.25, 0.52, 0.80, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 30
chk.inputs["Color1"].default_value = (.085, .10, .15, 1); chk.inputs["Color2"].default_value = (.10, .115, .17, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.2; sun.color = (1.0, .88, .78); sun.angle = math.radians(6)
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
