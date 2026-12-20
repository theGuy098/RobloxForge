# Dino 29 noir à croissants rouges — modélisation fidèle à reference.jpg, en bmesh.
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
coll = bpy.data.collections.new("monster_29_dino_noir_croissants")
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
CAP = dict(res=(640, 950), fov=40, dist=6.9, height=1.97, pitch=7.5, yaw=22.0, shift=(0.0, 0.0))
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


# ======================================================================= outils spécifiques : balayage (cornes, queue, griffes)
def sweep(pts, ws, ts, up=(0, 0, 1), n=6, rot0=0.0):
    """Tube facetté le long de pts ; demi-largeur ws[i] (côté) et demi-épaisseur ts[i]."""
    bm = bmesh.new(); rings = []
    P = [Vector(p) for p in pts]
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        u0 = Vector(up)
        if abs(t.dot(u0)) > .95: u0 = Vector((0, 1, 0))
        s = u0.cross(t).normalized(); u = t.cross(s).normalized()
        ring = []
        for k in range(n):
            a = rot0 + 2 * math.pi * k / n
            ring.append(bm.verts.new(p + s * ws[i] * math.cos(a) + u * ts[i] * math.sin(a)))
        rings.append(ring)
    for r in range(len(rings) - 1):
        for k in range(n):
            k2 = (k + 1) % n
            bm.faces.new((rings[r][k], rings[r][k2], rings[r + 1][k2], rings[r + 1][k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def claw(base, direction, L, w, n=4, sag=0.0):
    """Griffe : cône à n côtés de `base` dans `direction`."""
    d = Vector(direction).normalized()
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=w, radius2=0.004, depth=L)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, 0, L / 2)), verts=bm.verts)
    z = d; ref = Vector((0, 0, 1)) if abs(z.z) < .9 else Vector((1, 0, 0))
    x = ref.cross(z).normalized(); y = z.cross(x)
    return place(bm, base, Matrix((x, y, z)).transposed())

def blob(r, loc, seg=8, rings=5, rot=None, jitter=0.0):
    bm = sphere(r, (0, 0, 0), seg=seg, rings=rings)
    if jitter:
        import random; rnd = random.Random(int(abs(loc[0]) * 100 + abs(loc[1]) * 7 + abs(loc[2]) * 13))
        for v in bm.verts:
            if abs(v.co.z) < r[2] * .99: v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * jitter
    return place(bm, loc, rot)

B, BM, HR, BP, MR, TO, EO, GP = ("body_dark", "body_mid", "horn_red", "belly_pink", "mouth_red", "tooth", "eye_orange", "glow_pink")

CH_PIV, CH_ROT = Vector((0, .30, .90)), 0      # torse haut légèrement tourné vers la gauche de l'image
HD_PIV, HD_ROT = Vector((0, -.12, 1.30)), -40    # tête tournée (profil, gueule vers la gauche)

def rz(bm, deg, piv):
    bmesh.ops.transform(bm, matrix=Matrix.Translation(piv) @ eul(0, 0, deg).to_4x4() @ Matrix.Translation(-piv), verts=bm.verts)
    return bm

def mc(name, bm, mats, **kw):      # pièce du haut du corps
    return make(name, rz(bm, CH_ROT, CH_PIV), mats, **kw)
def mh(name, bm, mats, **kw):      # pièce de la tête (tournée, hors torse)
    for v in bm.verts: v.co.y = -.08 + (v.co.y + .08) * .82          # museau raccourci
    rz(bm, HD_ROT, HD_PIV); bmesh.ops.translate(bm, vec=Vector((.10, 0, 0)), verts=bm.verts)
    return make(name, bm, mats, **kw)

# ======================================================================= BASSIN ET HAUT DU CORPS
make("torso_core", blob((.46, .50, .42), (0, .32, .86), jitter=.02), B)
mc("chest", blob((.43, .42, .46), (.08, -.10, .98), jitter=.02), B, parent="torso_core")
make("neck", blob((.26, .28, .26), (0, -.12, 1.28), seg=7, rings=5), B, parent="chest")

# plaques de ventre : trois gradins empilés sur le poitrail, en léger décalage vers le bas-droite, face tournée vers la gauche
for i, (x, y, z, rx) in enumerate(((.12, -.50, 1.10, -14), (.17, -.47, .93, -10), (.22, -.42, .76, -6))):
    mc("belly_%d" % (i + 1), block((.54 + .03 * i, .14, .19), (x, y, z), R=eul(rx, 0, -22), bev=.025, seg=1), BP, parent="chest")

# crête dorsale + épaulières
mc("back_ridge", hull([(0, .0, 1.34), (0, .45, 1.40), (0, .95, 1.12), (.04, .45, 1.28), (-.04, .45, 1.28),
                       (.05, .0, 1.24), (-.05, .0, 1.24), (.06, .95, 1.04), (-.06, .95, 1.04)], bev=.01, seg=1), BM, parent="torso_core")
for s in (-1, 1):
    k = "r" if s > 0 else "l"
    mc("shoulder_plate_" + k, blob((.22, .30, .22), (s * .42, .08, 1.12), seg=7, rings=5, jitter=.03), BM, parent="chest")

# ======================================================================= TÊTE (tournée en profil)
mh("head", hull([(.24, -.08, 1.68), (-.24, -.08, 1.68), (.27, -.08, 1.38), (-.27, -.08, 1.38),
                 (.22, -.50, 1.70), (-.22, -.50, 1.70), (.21, -.55, 1.46), (-.21, -.55, 1.46),
                 (.16, -.95, 1.62), (-.16, -.95, 1.62), (.15, -.95, 1.46), (-.15, -.95, 1.46),
                 (.0, -.08, 1.74), (.0, -.45, 1.76)], bev=.03, seg=1), B, parent="neck")
mh("jaw", hull([(.24, -.08, 1.04), (-.24, -.08, 1.04), (.24, -.08, 1.26), (-.24, -.08, 1.26),
                (.20, -.95, 1.04), (-.20, -.95, 1.04), (.20, -.95, 1.16), (-.20, -.95, 1.16)], bev=.035, seg=1), B, parent="head")
mh("mouth_inner", hull([(.14, -.20, 1.15), (-.14, -.20, 1.15), (.14, -.86, 1.13), (-.14, -.86, 1.13),
                        (.14, -.20, 1.19), (-.14, -.20, 1.19), (.13, -.86, 1.17), (-.13, -.86, 1.17)]), MR, parent="head")
mh("tongue", hull([(.045, -.84, 1.16), (-.045, -.84, 1.16), (.045, -.96, 1.20), (-.045, -.96, 1.20),
                   (.05, -.94, 1.40), (-.05, -.94, 1.40), (.04, -.84, 1.36), (-.04, -.84, 1.36)], bev=.01, seg=1), MR, parent="head")
teeth = []
for i, y in enumerate((-.52, -.66, -.80, -.90)):
    for s in (-1, 1):
        teeth.append(claw((s * .15, y, 1.16), (0, 0, 1), .08, .024))
        if i < 3: teeth.append(claw((s * .13, y - .02, 1.44), (0, 0, -1), .08, .024))
mh("teeth", merge(*teeth), TO, parent="head", smooth=False)
for s in (-1, 1):
    k = "r" if s > 0 else "l"
    mh("brow_" + k, block((.13, .32, .09), (s * .21, -.38, 1.70), R=eul(0, 0, -s * 12), bev=.02, seg=1), BM, parent="head")
    mh("eye_" + k, hull([(s * .238, -.30, 1.56), (s * .238, -.48, 1.63), (s * .238, -.48, 1.70), (s * .238, -.32, 1.66),
                         (s * .262, -.30, 1.56), (s * .262, -.48, 1.63), (s * .262, -.48, 1.70), (s * .262, -.32, 1.66)]), EO, parent="head", smooth=False)

# cornes en croissant : proche (+X) grande et épaisse, lointaine plus fine et plus basse
for s in (-1, 1):
    k = "r" if s > 0 else "l"
    near = s > 0
    pts, ws, ts = [], [], []
    N = 9; R_ = .43 if near else .42; wmax = .15 if near else .11
    for i in range(N):
        th = math.radians((-68 + 148 * i / (N - 1)) if near else (-52 + 124 * i / (N - 1)))
        pts.append((s * (R_ * math.cos(th)) - (.16 if near else .02), -.10 - .06 * math.sin(th), 1.65 + R_ * math.sin(th) - (0 if near else .03)))
        f = i / (N - 1)
        ws.append(.03 + wmax * math.sin(math.pi * min(1, f * 1.0 + .06)) * (1 - f * .3))
        ts.append(.05 + .06 * math.sin(math.pi * f))
    ws[-1] = .012; ts[-1] = .012
    make("horn_" + k, sweep(pts, ws, ts, up=(0, 1, 0), n=6), HR, parent="neck")

# ======================================================================= QUEUE (courbe vers +X, relevée)
tp = [(0, .55, .95), (.2, .95, 1.07), (.5, 1.40, 1.30)]
make("tail_base", sweep(tp, (.34, .24, .15), (.32, .22, .14), n=6), B, parent="torso_core")
tp2 = [(.48, 1.38, 1.29), (.68, 1.65, 1.42), (.90, 1.95, 1.52)]
make("tail_tip", sweep(tp2, (.15, .09, .006), (.12, .07, .006), n=4), BM, parent="tail_base")

# ======================================================================= PATTES ARRIÈRE (écartées)
for s in (-1, 1):
    k = "r" if s > 0 else "l"
    x = .88 if s > 0 else -.72
    make("thigh_" + k, blob((.38, .46, .52), ((.54 if s > 0 else -.42), .28, .76), seg=9, rings=6, jitter=.025), B, parent="torso_core")
    make("shin_" + k, blob((.28, .30, .34), ((.66 if s > 0 else -.56), .12, .36), seg=8, rings=5, jitter=.02), B, parent="thigh_" + k)
    fr = eul(0, 0, 35) if s < 0 else Matrix.Identity(3)        # pied gauche (loin) tourné vers l'extérieur
    fp = Vector((x, .0, 0))
    def fl(bm): return place(bm, fp, fr) if False else bm
    foot = block((.50, .70, .22), (0, -.0, .11), bev=.07, seg=2, taper=(.95, .9))
    toes = []; cl = []
    for dx in (-.15, 0, .15):
        toes.append(block((.165, .26, .21), (dx * 1.05, -.40, .105), bev=.045, seg=2, taper=(.9, .8)))
        cl.append(claw((dx * 1.05, -.51, .11), (0, -1, -.30), .30 if dx == 0 else .26, .08))
    foot = place(foot, fp, fr); toes = [place(t, fp, fr) for t in toes]; cl = [place(c, fp, fr) for c in cl]
    make("foot_" + k, foot, B, parent="shin_" + k)
    make("toes_" + k, merge(*toes), B, parent="foot_" + k)
    make("foot_claws_" + k, merge(*cl), HR, parent="foot_" + k, smooth=False)

# ======================================================================= BRAS AVANT
for s in (-1, 1):
    k = "r" if s > 0 else "l"
    x = s * .36
    mc("shoulder_" + k, blob((.19, .21, .19), (x, -.10, 1.04)), B, parent="chest")
    mc("arm_" + k, segment((x, -.10, 1.04), (x + s * .03, -.22, .86), .26, .26, taper=(.85, .85), bev=.04, seg=1), B, parent="shoulder_" + k)
    mc("forearm_" + k, segment((x + s * .03, -.22, .88), (x + s * .03, -.44, .78), .22, .22, bev=.04, seg=1), B, parent="arm_" + k)
    mc("hand_" + k, block((.23, .23, .16), (x + s * .03, -.52, .72), bev=.04, seg=1), B, parent="forearm_" + k)
    cl = [claw((x + s * .03 + dx, -.62, .68), (0, -1, -.40), .15, .045) for dx in (-.07, .0, .07)]
    mc("hand_claws_" + k, merge(*cl), HR, parent="hand_" + k, smooth=False)

# ======================================================================= VFX : halo flottant, taches roses
_hp = [(1.02 * math.cos(2 * math.pi * i / 48) + .18, .40 * math.sin(2 * math.pi * i / 48) - .1, 2.39) for i in range(49)]
make("halo_ring", sweep(_hp, [.05] * 49, [.01] * 49, up=(0, 0, 1), n=4), GP, smooth=False)
for i, (x, y, z, r) in enumerate(((-.85, -.77, .03, .08), (-.33, -.78, .03, .10))):
    make("glow_spot_%d" % i, blob((r, r, r * .35), (x, y, z), seg=8, rings=4), GP, smooth=False)
make("glow_mote_0", blob((.03, .03, .012), (.29, 0, 2.29), seg=6, rings=3), GP, smooth=False)
make("glow_mote_1", blob((.04, .04, .02), (.38, .2, 1.81), seg=6, rings=3), GP, smooth=False)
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "dino_noir_croissants.blend"))

# ======================================================================= rendus
bmeshes = [o for o in meshes if not o.name.startswith(('halo', 'glow'))]
corners = [o.matrix_world @ Vector(c) for o in bmeshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.66, 0.52, 0.66, 1)   # lumière ambiante rosée (vue seulement par les rayons non-caméra)
wn["Background"].inputs[1].default_value = 1.5
sky = wn.new("ShaderNodeBackground")
tc = wn.new("ShaderNodeTexCoord"); sep = wn.new("ShaderNodeSeparateXYZ"); ramp = wn.new("ShaderNodeValToRGB")
wl.new(tc.outputs["Window"], sep.inputs[0]); wl.new(sep.outputs["Y"], ramp.inputs[0])
ramp.color_ramp.elements[0].position = 0.66; ramp.color_ramp.elements[0].color = (0.75, 0.74, 0.87, 1)
ramp.color_ramp.elements[1].position = 1.0; ramp.color_ramp.elements[1].color = (0.24, 0.55, 0.74, 1)
wl.new(ramp.outputs["Color"], sky.inputs[0])
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=4000); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground"); gmat.use_nodes = True
gn = gmat.node_tree.nodes; gl = gmat.node_tree.links
gp = gn["Principled BSDF"]
tco = gn.new("ShaderNodeTexCoord"); chk = gn.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 1.7
chk.inputs["Color1"].default_value = (.20, .225, .27, 1); chk.inputs["Color2"].default_value = (.225, .25, .30, 1)
gl.new(tco.outputs["Object"], chk.inputs["Vector"])
geo = gn.new("ShaderNodeNewGeometry"); ln = gn.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"
gl.new(geo.outputs["Position"], ln.inputs[0])
fr = gn.new("ShaderNodeValToRGB")
fr.color_ramp.elements[0].position = 9; fr.color_ramp.elements[0].color = (0, 0, 0, 1)
fr.color_ramp.elements[1].position = 30; fr.color_ramp.elements[1].color = (1, 1, 1, 1)
gl.new(ln.outputs["Value"], fr.inputs[0])
mx = gn.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.inputs[7].default_value = (.11, .075, .17, 1)
gl.new(fr.outputs["Color"], mx.inputs[0]); gl.new(chk.outputs["Color"], mx.inputs[6])
gl.new(mx.outputs[2], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.7; sun.color = (1.0, .66, .80); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(50), math.radians(0), math.radians(40))
scene.collection.objects.link(so)
pk = bpy.data.lights.new("pink", "POINT"); pk.energy = 25; pk.color = (1.0, .22, .38); pk.shadow_soft_size = .6
po = bpy.data.objects.new("pink", pk); po.location = (0.1, -.3, .15); scene.collection.objects.link(po)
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
