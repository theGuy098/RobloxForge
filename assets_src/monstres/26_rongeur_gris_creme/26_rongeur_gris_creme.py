# Rongeur gris-creme (26) - modelisation fidele a reference.jpg, en bmesh.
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
coll = bpy.data.collections.new("monster_26_rongeur_gris_creme")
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

M["ear_pink"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#C98A57")   # intérieur d'oreille orangé comme sur la capture

_pd = bpy.data.materials.new("mat_paw_dark"); _b = _pd.node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = hex_rgba("#2A2E5C"); _b.inputs["Roughness"].default_value = .7; M["paw_dark"] = _pd   # rainures des orteils (ton plus sombre du bleu nuit)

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


# ======================================================================= caméra de la capture (calée sur reference.jpg 640x950)
CAP = dict(res=(640, 950), fov=40, dist=3.9, height=0.80, pitch=5.0, yaw=28.0, shift=(-0.045, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
def cap_dir_to(p): return (Vector(p) - CAP["loc"]).normalized()

def ico(r, loc, R=None, sub=1):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    return place(bm, loc, R)

def surf(target, origin, d):
    loc, nor, _, _ = BVH[target].ray_cast(Vector(origin), Vector(d).normalized())
    return loc, nor

def whisker(a, b, w=.008):
    a, b = Vector(a), Vector(b)
    return segment(a, b, w, w, bev=0, seg=1)

CREAM, BLUE, NAVY, ROSE, EARP, BLK, WHT = "cream", "blue_grey", "paw_navy", "rose", "ear_pink", "black", "white"
F = dict(smooth=False)   # grandes facettes low-poly comme la capture

# ======================================================================= CORPS (volumes facettés)
make("body", ico((.22, .25, .19), (0, .04, .32)), CREAM, **F)
make("chest", ico((.23, .2, .25), (0, -.17, .29)), CREAM, parent="body", **F)
make("back_saddle", ico((.22, .27, .14), (0, .0, .42)), BLUE, parent="body", **F)
make("rump", ico((.2, .14, .17), (0, .16, .36)), BLUE, parent="body", **F)
for s, k in ((-1, "l"), (1, "r")):
    make("shoulder_" + k, ico((.1, .21, .15), (s * .15, -.02, .4)), BLUE, parent="chest", **F)
    make("thigh_" + k, ico((.11, .15, .2), (s * .17, .16, .26)), CREAM, parent="rump", **F)
    make("haunch_" + k, ico((.08, .11, .09), (s * .17, .16, .36)), BLUE, parent="rump", **F)

# ======================================================================= PATTES : colonnes crème facettées + pieds bleu nuit à 3 orteils
def leg(top, bot, rt, rb, n=7):
    top, bot = Vector(top), Vector(bot)
    pts = []
    for c, r in ((top, rt), (bot, rb)):
        for i in range(n):
            a = 2 * math.pi * i / n
            pts.append(c + Vector((r[0] * math.cos(a), r[1] * math.sin(a), 0)))
    return hull(pts, bev=0.0)

def paw(x, y, w=.11, L=.17, h=.075):
    parts = [hull([(x - w * .9, y + L * .4, 0), (x + w * .9, y + L * .4, 0), (x - w, y - L * .1, 0), (x + w, y - L * .1, 0),
                   (x - w * .8, y - L * .6, 0), (x + w * .8, y - L * .6, 0),
                   (x - w * .75, y + L * .35, h * 1.0), (x + w * .75, y + L * .35, h * 1.0),
                   (x - w * .85, y - L * .1, h * .95), (x + w * .85, y - L * .1, h * .95),
                   (x - w * .7, y - L * .55, h * .6), (x + w * .7, y - L * .55, h * .6)], bev=.012, seg=1)]
    return merge(*parts)

def slits(x, y, w, L, h):
    """Rainures entre les orteils (3 orteils) : fines lames sombres sur la face avant du pied."""
    return merge(*[block((.01, .012, h * .55), (x + dx * w, y - L * .66, h * .42), bev=0, seg=1) for dx in (-.34, .34)])

for s, k in ((-1, "l"), (1, "r")):
    make("fleg_" + k, merge(ico((.125, .12, .2), (s * .18, -.23, .2), sub=1), leg((s * .17, -.2, .3), (s * .185, -.25, .07), (.115, .105), (.1, .1))), CREAM, parent="chest", **F)
    make("fpaw_" + k, paw(s * .18, -.26, w=.125, L=.21, h=.085), NAVY, parent="fleg_" + k, **F)
    make("fpaw_slits_" + k, slits(s * .18, -.26, .125, .21, .085), "paw_dark", parent="fpaw_" + k, smooth=False)
    make("rleg_" + k, leg((s * .17, .16, .22), (s * .18, .16, .06), (.09, .12), (.075, .09)), CREAM, parent="thigh_" + k, **F)
    make("rpaw_" + k, paw(s * .17, .16, w=.105, L=.18, h=.075), NAVY, parent="rleg_" + k, **F)
    make("rpaw_slits_" + k, slits(s * .17, .16, .105, .18, .075), "paw_dark", parent="rpaw_" + k, smooth=False)

# ======================================================================= QUEUE rose : palette arrondie relevée vers l'arrière
tail = ico((.14, .25, .12), (.11, .45, .38), eul(-14, 0, 18))
make("tail", tail, ROSE, parent="rump", **F)

# ======================================================================= TÊTE
HC = (0, -.42, .58)
HP = Vector((0, -.28, .5)); HRM = Matrix.Rotation(math.radians(-2), 3, 'Z')
def hp(v): return HP + HRM @ (Vector(v) - HP)
def hp_inv(v): return HP + HRM.inverted() @ (Vector(v) - HP)
def pix_hit(px, targets):
    """Rayon de la caméra de capture passant par le pixel px ; renvoie le point/normale le plus proche sur `targets`."""
    Rc = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()
    f = 475 / math.tan(math.radians(CAP["fov"] / 2))
    d = (Rc @ Vector((0, 0, -1)) + Rc @ Vector((1, 0, 0)) * ((px[0] - 320) / f + CAP["shift"][0] * 950 / f)
         + Rc @ Vector((0, 1, 0)) * (-(px[1] - 475) / f + CAP["shift"][1] * 950 / f)).normalized()
    best = None
    for tg in targets:
        l2, n2 = surf(tg, CAP["loc"], d)
        if l2 is not None and (best is None or (l2 - CAP["loc"]).length < best[2]): best = (l2, n2, (l2 - CAP["loc"]).length)
    return best[0], best[1]
def hx(bm):
    bmesh.ops.transform(bm, matrix=(Matrix.Translation(HP) @ HRM.to_4x4() @ Matrix.Translation(-HP)), verts=bm.verts); return bm
make("neck", ico((.16, .13, .13), (0, -.33, .5)), CREAM, parent="chest", **F)
make("head", hx(ico((.23, .2, .19), HC)), CREAM, **F)
make("head_cap", hx(ico((.236, .205, .13), (0, -.43, .70), eul(10, 0, 0))), BLUE, parent="head", **F)
mz = hull([(-.09, -.56, .47), (.09, -.56, .47), (-.105, -.56, .63), (.105, -.56, .63),
           (-.045, -.69, .52), (.045, -.69, .52), (-.05, -.69, .6), (.05, -.69, .6)], bev=.012, seg=1)
make("face_mask", hx(ico((.125, .13, .07), (0, -.545, .668), eul(16, 0, 0))), BLUE, parent="head", **F)
make("muzzle", hx(mz), CREAM, parent="head", **F)
make("nose", hx(ico((.055, .05, .042), (0, -.695, .6), eul(-15, 0, 0), sub=0)), BLK, parent="muzzle", **F)
make("mouth_line", hx(block((.075, .008, .008), (0, -.685, .53), bev=0, seg=1)), BLK, parent="muzzle", smooth=False)
for s, k in ((1, "r"), (-1, "l")):
    # oeil : ellipse noire posée sur la surface (axe fin = normale) ; l'oeil proche est visé depuis la caméra de la capture
    if s == 1:
        loc, nor = pix_hit((303, 417), ("head", "head_cap", "face_mask"))
        EYE0 = hp_inv(loc)
    else:
        m_ = Vector((-EYE0.x, EYE0.y, EYE0.z)); P_ = hp(m_)
        dd = (P_ - hp(HC)).normalized()
        loc, nor = None, None
        for tg in ("head", "head_cap", "face_mask"):
            l2, n2 = surf(tg, P_ + dd * .3, -dd)
            if l2 is not None and (loc is None or (l2 - P_ - dd * .3).length < (loc - P_ - dd * .3).length): loc, nor = l2, n2
    R = frame(loc, loc + nor, up=Vector((0, 0, 1)))
    make("eye_" + k, place(ico((.07, .052, .014), (0, 0, 0), sub=1), loc + nor * .002, R @ eul(0, 0, 20)), BLK, parent="head", **F)
    make("eye_glint_" + k, place(ico((.016, .02, .006), (0, 0, 0), sub=0), loc + nor * .012 + R @ Vector((-.018, .014, 0)), R), WHT, parent="eye_" + k, **F)
    # oreille arrondie plate + intérieur rose
    ex = s * .165
    R = eul(-5, s * 22, s * 35)
    make("ear_" + k, hx(ico((.105, .03, .12), (ex, -.35, .75), R, sub=2)), CREAM, parent="head", **F)
    n = R @ Vector((0, -1, 0))
    make("ear_inner_" + k, hx(ico((.065, .012, .085), Vector((ex, -.35, .75)) + n * .026, R, sub=1)), EARP, parent="ear_" + k, **F)
    # moustaches
    for j, (dx, dy, dz) in enumerate(((.15, -.08, .03), (.16, -.04, -.01), (.14, -.01, -.06))):
        a = hp((s * .08, -.65, .56 - j * .015))
        make("whisker_%s%d" % (k, j), whisker(a, a + HRM @ Vector((s * dx, dy, dz)), .007), WHT, parent="muzzle", smooth=False)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "rongeur_gris_creme.blend"))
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
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sp = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Generated"], sp.inputs[0]); wl.new(sp.outputs["Z"], ramp.inputs[0]); wl.new(ramp.outputs[0], sky.inputs[0])
ramp.color_ramp.elements[0].position = 0.0; ramp.color_ramp.elements[0].color = hex_rgba("#BFD9E6")
ramp.color_ramp.elements[1].position = 0.4; ramp.color_ramp.elements[1].color = hex_rgba("#3FA8DA")
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=2000); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 1.7
gtc = gmat.node_tree.nodes.new("ShaderNodeTexCoord"); gmat.node_tree.links.new(gtc.outputs["Object"], chk.inputs["Vector"])
chk.inputs["Color1"].default_value = hex_rgba("#454D64"); chk.inputs["Color2"].default_value = hex_rgba("#4A526D")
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
