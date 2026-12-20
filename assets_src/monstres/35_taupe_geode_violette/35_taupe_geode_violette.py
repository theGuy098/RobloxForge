# 35 taupe_geode_violette — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 35_taupe_geode_violette.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_35_taupe_geode_violette")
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
    b.inputs["Roughness"].default_value = {"matte": .85, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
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
CAP = dict(res=(640, 950), fov=40, dist=6.3, height=1.95, pitch=10.2, yaw=22.0, shift=(0.0, 0.0), tgt=(-.05, -.2, .8))
CAP["loc"] = Vector((CAP["tgt"][0] + CAP["dist"] * math.sin(math.radians(CAP["yaw"])), CAP["tgt"][1] - CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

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

# ======================================================================= MONSTRE : taupe-sanglier aux oreilles géode
import random
def ico(size, loc, rot=(0, 0, 0), sub=2, jit=0.06, seed=1, flat_bottom=None):
    """Icosphère facettée (dia = size), déformée légèrement, tournée (deg) autour de son centre."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=.5)
    rnd = random.Random(seed)
    for v in bm.verts:
        k = 1 + rnd.uniform(-jit, jit)
        v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2] * k))
    if flat_bottom is not None:
        for v in bm.verts: v.co.z = max(v.co.z, flat_bottom)
    return place(bm, loc, eul(*rot))

def cone_y(r, L, loc, rot, n=5):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=0, depth=L)
    return place(bm, loc, eul(*rot))

def disc(r, th, loc, rot, n=10, taper=1.0, jit=0.0, seed=0):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r * taper, depth=th)
    rnd = random.Random(seed)
    for v in bm.verts:
        if jit: k = 1 + rnd.uniform(-jit, jit); v.co.x *= k; v.co.y *= k
    return place(bm, loc, eul(*rot))

FLAT = dict(smooth=False)
def mk(name, bm, mat, parent=None): return make(name, bm, mat, parent=parent, smooth=False)

# --- corps
mk("body_core", ico((1.1, 1.5, .9), (0, .1, .56), seed=3, sub=1), "fur_brown")
mk("back_bump", ico((.7, .7, .38), (0, .3, 1.0), seed=4, sub=1), "fur_light", "body_core")
mk("chest", ico((1.05, .9, .9), (0, -.55, .52), seed=5), "fur_brown", "body_core")
mk("neck_fold", ico((.8, .6, .5), (0, -.5, .88), seed=6, sub=1), "fur_light", "chest")
mk("rump", ico((1.0, .85, .8), (0, .7, .54), seed=7, sub=1), "fur_light", "body_core")
mk("tail_stub", cone_y(.12, .4, (0, 1.2, .72), (-70, 0, 0)), "fur_brown", "rump")
for s, n in ((1, "L"), (-1, "R")):
    mk("shoulder_rock_f." + n, ico((.5, 1.0, 1.35), (s * (.84 + (.02 if s < 0 else 0)), -.2, .7 - (.08 if s < 0 else 0)), (0, -s * 34, -s * 8), seed=8 + (s > 0), sub=1, jit=.09), "rock_dark", "chest")
    mk("haunch_rock." + n, ico((.45, .7, .55), (s * .64, .6, .68), (0, 0, -s * 8), seed=10 + (s > 0), sub=1), "rock_dark", "rump")

# --- tête (le groupe tête pivote de -12 deg autour du cou)
def mkh(name, bm, mat, parent=None):
    bmesh.ops.rotate(bm, cent=(0, -.5, .6), matrix=eul(0, 0, -20), verts=bm.verts)
    bmesh.ops.translate(bm, vec=(.2, 0, 0), verts=bm.verts)
    return mk(name, bm, mat, parent)
mkh("head", ico((1.0, .9, .85), (0, -.85, .76), seed=12), "fur_brown", "chest")
sn = bmesh.new(); bmesh.ops.create_cube(sn, size=1)
for v in sn.verts:
    t = (v.co.y + .5)
    k = .8 + .2 * t
    v.co = Vector((v.co.x * .46 * k, v.co.y * .5, v.co.z * .38 * k))
chamfer(sn, .025, 1)
mkh("snout", ico((.62, .85, .46), (0, -1.33, .48), (22, 0, 0), sub=1, jit=.05, seed=40), "snout_pink", "head")
for s, n in ((1, "L"), (-1, "R")):
    mkh("nostril." + n, block((.1, .05, .1), (s * .11, -1.55, .44), bev=0), "nose_dark", "snout")
    mkh("eye." + n, block((.1, .05, .06), (s * .3, -1.2, .86), eul(0, -s * 10, 0), bev=0), "eye_yellow", "head")
    mkh("brow." + n, block((.24, .1, .07), (s * .3, -1.17, .92), eul(0, -s * 10, s * 15), bev=.01, seg=1), "fur_brown", "head")
    mkh("cheek_ruff." + n, ico((.46, .5, .42), (s * .5, -1.0, .4), (0, 0, s * 20), sub=0, jit=.12, seed=14 + (s > 0)), "cream", "head")
mkh("forehead", ico((.8, .6, .4), (0, -.75, 1.02), seed=17, sub=1), "fur_light", "head")
mkh("chin_ruff", ico((.45, .3, .3), (0, -1.17, .3), seed=16), "cream", "head")

# --- oreilles géode (coque en dôme + anneaux en gradins, construits dans un repère local d'axe d)
for s, n in ((1, "L"), (-1, "R")):
    c = Vector((s * .7, .35, 1.15))
    d = Vector((-s * .12, -.62, .75)).normalized()
    R = frame(c, c + d, Vector((0, 0, 1)))
    dome = ico((1.45, 1.75, .9), (0, 0, 0), seed=20 + (s > 0), jit=.06)
    mk("ear_dome." + n, place(dome, c - d * .1 + Vector((s * .05, .06, .1)), R), "rock_dark", "body_core")
    for i, (r, mt) in enumerate(((.5, "geode_pale"), (.4, "geode_magenta"), (.28, "geode_deep"))):
        bm = disc(r, .06, (0, 0, 0), (0, 0, 0), n=(10, 9, 11)[i], jit=.13, seed=i + 3 * (s > 0))
        for v in bm.verts: v.co.y *= 1.18
        yl = R.col[1]
        p = c + d * (.36 + .07 * i) + Vector((-s * .05, 0, -.08)) - yl * (.06 * i) - R.col[0] * s * .03 * i
        mk(mt + "." + n, place(bm, p, R), mt, "ear_dome." + n)

# --- pattes
for s, n in ((1, "L"), (-1, "R")):
    mk("fl_leg." + n, ico((.55, .6, .65), (s * .62, -.55, .33), seed=30 + (s > 0), jit=.04), "fur_brown", "chest")
    mk("fl_paw." + n, block((.62, .66, .3), (s * .66, -.68, .15), bev=.04, seg=1, taper=(.9, .85)), "fur_brown", "fl_leg." + n)
    for k, (dx, L) in enumerate(((-.2, .27), (0, .33), (.2, .27))):
        mk("claw_fl_%d.%s" % (k, n), cone_y(.105, L, (s * (.66 + dx), -1.04 - L / 2 + .1, .15), (98, 0, 0), n=6), "cream", "fl_paw." + n)
    mk("rl_leg." + n, ico((.55, .65, .6), (s * .5, .7, .32), seed=34 + (s > 0), jit=.04, sub=1), "fur_brown", "rump")
    mk("rl_paw." + n, block((.5, .55, .2), (s * .5, .45, .1), bev=0, taper=(.9, .9)), "fur_brown", "rl_leg." + n)
    for k, (dx, L) in enumerate(((-.16, .22), (0, .28), (.16, .22))):
        mk("claw_rl_%d.%s" % (k, n), cone_y(.07, L, (s * (.5 + dx), .17 - L / 2 + .1, .16), (112, 0, 0)), "cream", "rl_paw." + n)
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "taupe_geode_violette.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.84, 0.95, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.6
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.30, 0.585, 0.745, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 30
chk.inputs["Color1"].default_value = (.09, .108, .17, 1); chk.inputs["Color2"].default_value = (.105, .125, .19, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.7; sun.color = (1.0, .97, .95); sun.angle = math.radians(6)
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
