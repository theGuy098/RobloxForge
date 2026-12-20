# Crocodile violet à herbe (28) — modélisation bmesh fidèle à reference.jpg.
# Usage : blender --background --python 28_crocodile_violet_herbe.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_28_crocodile_violet_herbe")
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

def extra_mat(id, hexv, rough=.75):
    m = bpy.data.materials.new("mat_" + id); b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hex_rgba(hexv); b.inputs["Roughness"].default_value = rough; M[id] = m
extra_mat("mane_pink", "#B07CA4")        # plaques rose-mauve de la crinière (mesuré sur la capture)
extra_mat("mane_pink_dark", "#8E5A86")
extra_mat("mouth_dark", "#4A2638")
extra_mat("jaw_grey", "#A08E98")
extra_mat("green_yel", "#A6C23C")
extra_mat("scar_pink", "#E07C98")
M["jaw_pale"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#A8939C")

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


# ======================================================================= modèle dessiné directement à l'échelle de la fiche (S = 1)
S = 0.9
SZ = 0.9   # écrasement vertical : silhouette basse et trapue de la capture
_make = make
def make(name, bm, mats, **kw):
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((S, S, S * SZ, 1)), verts=bm.verts)
    return _make(name, bm, mats, **kw)

V = Vector
def tri_pt(base, d, L, r, n=4, rot=0.0, flat=1.0):
    """Cône facetté (dent, griffe) : base centrée en `base`, pointe à base + d*L."""
    base, d = V(base), V(d).normalized(); up = V((0, 0, 1)) if abs(d.z) < .9 else V((0, 1, 0))
    x = up.cross(d).normalized(); y = d.cross(x)
    pts = [base + (x * math.cos(rot + 2 * math.pi * i / n) + y * math.sin(rot + 2 * math.pi * i / n) * flat) * r for i in range(n)]
    pts.append(base + d * L)
    return hull(pts)

def slab(c, size, R=None, bev=0, taper=(1, 1), shear=(0, 0)):
    return block(size, c, R, bev=bev, seg=1, taper=taper, shear=shear)

# ======================================================================= TRONC : coque bombée, ventre brun gris
TZ = .56
make("body_core", sphere((.50, .64, .33), (0, .08, TZ - .06), seg=10, rings=6), ("hide_purple", "belly"),
     mat_fn=lambda p, c: 1 if c.z < TZ - .02 else 0)
# plaques dorsales en écailles qui se chevauchent
for i, (y, z, w) in enumerate(((-.12, .84, .56), (.10, .85, .56), (.31, .82, .50), (.50, .77, .42))):
    make("back_plate%d" % (i + 1), slab((0, y, z), (w, .30, .06), eul(-8 + i * 4, 0, 0), bev=0, taper=(.8, .9)),
         ("hide_light", "hide_purple")[i % 2], parent="body_core")

make("neck", sphere((.44, .34, .36), (0, -.40, .70), seg=8, rings=5), "hide_purple", parent="body_core")

# ======================================================================= TÊTE : volume facetté arrondi, museau effilé, mâchoire pâle
def octa(y, w, zt, zb, ch=.62):
    h = zt - zb
    return [(s * w * ch, y, zt) for s in (-1, 1)] + [(s * w, y, zt - .32 * h) for s in (-1, 1)] + \
           [(s * w, y, zb + .30 * h) for s in (-1, 1)] + [(s * w * ch * .85, y, zb) for s in (-1, 1)]
upper = hull(octa(-.46, .34, .90, .60) + octa(-.66, .36, .93, .60) + octa(-.86, .30, .88, .61) + octa(-1.04, .22, .80, .62)
             + octa(-1.12, .15, .75, .63), bev=.03, seg=1)
make("head_upper", upper, "hide_purple", parent="body_core")
# bourrelet sombre qui recouvre en partie l'oeil
make("brow_dark", merge(*[hull([(s * .12, -.54, .93), (s * .36, -.60, .86), (s * .12, -.90, .93), (s * .37, -.94, .79),
                                (s * .10, -.56, 1.0), (s * .32, -.64, .97), (s * .10, -.90, 1.0), (s * .34, -.94, .90)], bev=.012, seg=1)
                          for s in (-1, 1)]), "hide_dark", parent="head_upper")
make("snout_top", hull([(-.15, -.92, .86), (.15, -.92, .86), (-.11, -1.10, .79), (.11, -1.10, .79),
                        (-.19, -.92, .80), (.19, -.92, .80), (-.14, -1.10, .74), (.14, -1.10, .74)], bev=.01, seg=1),
     "hide_light", parent="head_upper")
make("mouth_in", hull([(-.25, -.52, .61), (.25, -.52, .61), (-.15, -1.10, .62), (.15, -1.10, .62),
                       (-.25, -.54, .44), (.25, -.54, .44), (-.14, -1.08, .46), (.14, -1.08, .46)]), "mouth_dark", parent="head_upper")
jaw = hull(octa(-.52, .31, .52, .26, .8) + octa(-.76, .29, .52, .25, .8) + octa(-.98, .21, .50, .30, .8) + octa(-1.09, .14, .49, .34, .8), bev=.02, seg=1)
make("jaw_lower", jaw, "jaw_pale", parent="head_upper")
for s, n in ((-1, "eye_l"), (1, "eye_r")):
    make(n, hull([(s * .355, -.74, .82), (s * .385, -.78, .78), (s * .39, -.90, .76), (s * .365, -.90, .81),
                  (s * .32, -.74, .82), (s * .35, -.78, .76), (s * .36, -.90, .73), (s * .33, -.90, .79)]), "eye_white", parent="head_upper", smooth=False)
# dents : gros crocs asymétriques à l'avant, petites dents derrière
teeth = []
for i, y in enumerate((-1.05, -.91, -.77, -.63)):
    for s in (-1, 1):
        L = (.10, .075, .09, .065)[i] * (1.2 if s > 0 else .85)
        teeth.append(tri_pt((s * (.20 + .045 * i), y, .62), (0, -.05 * (i == 0), -1), L, .033))
# crocs avant : un énorme à droite (côté caméra), un plus court et tordu à gauche
teeth.append(tri_pt((.12, -1.115, .66), (.05, -.12, -1), .20, .05))
teeth.append(tri_pt((-.10, -1.11, .65), (-.10, -.10, -1), .13, .04))
teeth.append(tri_pt((.02, -1.12, .64), (0, -.1, -1), .09, .03))
for i, y in enumerate((-.98, -.82, -.66)):
    for s in (-1, 1):
        teeth.append(tri_pt((s * (.23 + .03 * i), y, .47), (0, 0, 1), .10 if i % 2 else .07, .028))
teeth.append(tri_pt((-.06, -1.09, .48), (0, -.1, 1), .12, .035))
teeth.append(tri_pt((.07, -1.09, .48), (0, -.1, 1), .08, .03))
make("teeth", merge(*teeth), "tooth_white", parent="head_upper")

# ======================================================================= PATTES AVANT : épaule massive, avant-bras, pied plat à trois orteils griffus
def foot(name, cx, cy, parent, sc=1.0, ang=0):
    R = eul(0, 0, ang)
    pieces = [block((.36 * sc, .30 * sc, .14 * sc), (cx, cy, .07 * sc), R, bev=.03, seg=1, taper=(.95, .8))]
    claws = []
    for k, dx in enumerate((-.115, 0, .115)):
        off = R @ V((dx * sc, -.17 * sc, 0))
        pieces.append(block((.105 * sc, .17 * sc, .10 * sc), (cx + off.x, cy + off.y, .05 * sc), R, bev=0, seg=1, taper=(.95, .85)))
        cp = R @ V((dx * sc, -.26 * sc, .04 * sc))
        claws.append(tri_pt((cx + cp.x, cy + cp.y, .045 * sc), R @ V((0, -1, -.12)), .11 * sc, .038 * sc, flat=1.2))
    make(name, merge(*pieces), "hide_dark", parent=parent)
    make(name + "_claws", merge(*claws), "tooth_white", parent=name)

for s in (-1, 1):
    k = "r" if s > 0 else "l"
    # épaule : trois plaques en gradins qui descendent le long du flanc
    make("shoulder_" + k, hull([(s * .22, -.62, .90), (s * .70, -.54, .78), (s * .22, -.04, .92), (s * .72, -.04, .74),
                               (s * .30, -.62, .50), (s * .78, -.50, .46), (s * .30, -.04, .48), (s * .80, -.06, .44)], bev=.035, seg=1),
         "hide_purple", parent="body_core")
    make("shoulder_plates_" + k, merge(*[slab((s * (.44 + .07 * n), -.34 + .05 * n, .94 - .095 * n), (.42 - .02 * n, .46 - .03 * n, .07), eul(0, s * (8 + 10 * n), 0), bev=0, taper=(.85, .9))
                                         for n in range(5)]), "hide_light", parent="shoulder_" + k)
    make("foreleg_" + k, hull([(s * .52, -.62, .40), (s * .80, -.52, .38), (s * .52, -.18, .40), (s * .80, -.14, .36),
                              (s * .56, -.74, .10), (s * .76, -.72, .10), (s * .58, -.50, .06), (s * .76, -.48, .06)], bev=.03, seg=1),
         "hide_purple", parent="shoulder_" + k)
    foot("fore_foot_" + k, s * .67, -.84, "foreleg_" + k, sc=1.1)

# ======================================================================= PATTES ARRIÈRE : cuisse trapue, petit pied à griffes
for s in (-1, 1):
    k = "r" if s > 0 else "l"
    make("hindleg_" + k, hull([(s * .36, .08, .70), (s * .68, .14, .62), (s * .36, .56, .72), (s * .66, .56, .58),
                              (s * .50, .06, .08), (s * .70, .12, .08), (s * .50, .40, .06), (s * .68, .40, .06)], bev=.03, seg=1),
         "hide_purple", parent="body_core")
    foot("hind_foot_" + k, s * .60, -.05, "hindleg_" + k, sc=.78)

# ======================================================================= QUEUE : vertèbres effilées, lamelles dorsales en dents de scie, éventail terminal
N = 5
segs, lam = [], []
for i in range(N):
    t = i / (N - 1)
    y0 = .72 + i * .155; w = .52 * (1 - t) + .24 * t; h = .40 * (1 - t) + .20 * t
    z = .52 - .20 * t
    segs.append(block((w, .26, h), (0, y0, z), eul(4, 0, 0), bev=0, seg=1, taper=(.9, .9)))
    lam.append(block((w * .95, .26, .06), (0, y0 - .04, z + h / 2 + .04), eul(-26, 0, 0), bev=0, seg=1, taper=(.7, 1)))
    for s_ in (-1, 1):
        lam.append(block((.06, .22, h * .95), (s_ * (w / 2 + .01), y0 + .02, z), eul(0, 0, s_ * 10), bev=0, seg=1))
make("tail_core", merge(*segs), "hide_dark", parent="body_core")
make("tail_plates", merge(*lam), "mane_pink_dark", parent="tail_core")
# éventail terminal : lamelles plates qui s'ouvrent dans un plan incliné de 40° sur l'horizontale
fan, fan2 = [], []
c0 = V((0, 1.38, .30)); PH = math.radians(40)
nrm = V((-math.sin(PH), 0, math.cos(PH))); lat = V((math.cos(PH), 0, math.sin(PH)))
for k in range(9):
    a = math.radians(-64 + k * 16); L = .66 - abs(k - 4) * .05
    d = (V((0, 1, 0)) * math.cos(a) + lat * math.sin(a)).normalized()
    fan.append(segment(c0, c0 + d * L, .17, .03, taper=(.55, 1), bev=0, seg=1, up=nrm))
make("tail_fan", merge(*fan), "mane_pink", parent="tail_core")
for k in (1, 3, 5, 7):
    a = math.radians(-64 + k * 16); d = (V((0, 1, 0)) * math.cos(a) + lat * math.sin(a)).normalized()
    o = nrm * -.045
    fan2.append(segment(c0 + o, c0 + o + d * .5, .08, .025, taper=(.5, 1), bev=0, seg=1, up=nrm))
make("tail_fan_under", merge(*fan2), "mane_pink_dark", parent="tail_core")

# ======================================================================= HERBE / CRINIÈRE : tufs orange irréguliers, plaques rose-mauve, longs brins vert-jaune
tufts = [((0.01, -.50, .96), (.05, -.46, 1.34), .10, .9), ((-.07, -.54, .96), (-.19, -.50, 1.20), .07, .0), ((.08, -.52, .96), (.22, -.55, 1.14), .055, .5),
         ((-.20, -.50, .94), (-.32, -.46, 1.10), .05, .0), ((.27, -.40, .93), (.30, -.38, 1.04), .045, .0), ((.03, -.44, .97), (-.03, -.36, 1.22), .05, .0),
         ((.16, -.46, .97), (.16, -.44, 1.28), .04, .0)]
og = []
for a_, b_, w, kink in tufts:
    a_, b_ = V(a_), V(b_)
    if kink:   # brin brisé : deux segments
        m = (a_ + b_) / 2 + V((.04, .03, 0))
        og += [segment(a_, m, w, .03, taper=(.9, .8), bev=0, seg=1, up=V((0, 1, 0))), segment(m, b_, w * .8, .03, taper=(.55, .9), bev=0, seg=1, up=V((0, 1, 0)))]
    else:
        og.append(segment(a_, b_, w, .03, taper=(.7, 1), bev=0, seg=1, up=V((0, 1, 0))))
make("grass_orange", merge(*og), "grass_orange", parent="head_upper")
# plaques rose-mauve épaisses sur le crâne et la nuque
HP = ((( .02, -.46, .99), (.62, .38, .16), -12, 4, "mane_pink"), ((-.27, -.48, .95), (.36, .30, .09), -6, 24, "mane_pink_dark"),
      (( .34, -.40, .98), (.46, .36, .16), -14, -20, "mane_pink"), ((.06, -.14, 1.00), (.56, .36, .15), -22, 0, "mane_pink_dark"),
      (( .40, -.10, .94), (.44, .34, .15), -26, -24, "mane_pink"), ((-.18, -.12, .97), (.40, .32, .09), -20, 16, "mane_pink"),
      ((.02, .14, .96), (.50, .34, .09), -26, 0, "mane_pink_dark"))
for i, (c, sz, r, z, mt) in enumerate(HP):
    make("mane_plate%d" % i, slab(c, sz, eul(r, 0, z), bev=0, taper=(.8, .75)), mt, parent="head_upper")
gl = []
for a_, b_, w in (((-.40, -.52, .99), (-.54, -.50, .98), .08), ((.12, -.38, 1.02), (.30, -.38, 1.08), .10)):
    gl.append(segment(a_, b_, w, .025, taper=(.8, 1), bev=0, seg=1))
# longs brins épais vert-jaune qui pendent de la nuque sur l'épaule
strands = [((.34, -.50, 1.02), (.56, -.62, .62), .11), ((.42, -.48, 1.02), (.70, -.58, .56), .12), ((.50, -.44, 1.00), (.80, -.54, .62), .11),
           ((.26, -.52, 1.02), (.42, -.66, .74), .09), 
           ((-.30, -.46, 1.02), (-.50, -.56, .64), .10), ((-.40, -.42, 1.00), (-.64, -.48, .58), .10)]
for a_, b_, w in strands:
    gl.append(segment(a_, b_, w, .035, taper=(.6, 1), bev=0, seg=1, up=V((1, 0, 0))))
make("grass_green", merge(*gl), "green_yel", parent="head_upper")

# cicatrice rose sur la mâchoire (deux entailles croisées)
make("jaw_scar", merge(block((.014, .20, .020), (.324, -.68, .415), eul(42, 0, 0), bev=0), block((.014, .09, .016), (.324, -.74, .395), eul(42, 0, 0), bev=0),
                       block((.014, .08, .014), (.324, -.61, .445), eul(42, 0, 0), bev=0)),
     "scar_pink", parent="jaw_lower", smooth=False)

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
# pieds exactement à z=0
if abs(zmin) > 1e-4:
    for o in meshes:
        if o.parent is None: o.location.z -= zmin
    bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "crocodile_violet_herbe.blend"))

# ======================================================================= caméra de la capture (calée sur reference.jpg 640x950)
CAP = dict(res=(640, 950), fov=30, dist=8.6, height=1.2, pitch=4.0, yaw=42.0, shift=(-0.08, 0.015), aim=(0.0, 0.7, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W"); world.use_nodes = True
wn = world.node_tree.nodes; wl = world.node_tree.links
bg = wn["Background"]; bg.inputs[0].default_value = (0.55, 0.60, 0.75, 1); bg.inputs[1].default_value = 0.55
# ciel en dégradé (vu seulement par la caméra) : bleu franc en haut, bleu pâle à l'horizon
tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Generated"], sep.inputs[0]); wl.new(sep.outputs["Z"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = (0.50, 0.68, 0.74, 1)
ramp.color_ramp.elements[1].position = 0.33; ramp.color_ramp.elements[1].color = (0.175, 0.52, 0.73, 1)
sky = wn.new("ShaderNodeBackground"); wl.new(ramp.outputs[0], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(bg.outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=200); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 45
chk.inputs["Color1"].default_value = (.16, .18, .27, 1); chk.inputs["Color2"].default_value = (.145, .165, .25, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.2; sun.color = (1.0, .86, .82); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(55), math.radians(0), math.radians(25))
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
    ground.hide_render = True
    shoot("capture_alpha", co, CAP["res"], transparent=True)
    ground.hide_render = False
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
