# Monstre 15 : orque-dino magma — modélisation fidèle à reference.jpg, en bmesh (coordonnées monde, regarde vers -Y).
# Usage : blender --background --python 15_orque_dino_magma.py -- <dossier_fiche> <dossier_sortie> [vues]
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
coll = bpy.data.collections.new("monster_15_orque_dino_magma")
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
    b.inputs["Specular IOR Level"].default_value = .12
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .75
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0   # 1.0 : couleur affichée = hex de la palette (vue Standard)
    M[c["id"]] = m
    if c["finish"] == "emissive": b.inputs["Base Color"].default_value = (.02, .01, 0, 1); b.inputs["Emission Strength"].default_value = .85

M["cheek"] = bpy.data.materials.new("mat_cheek")
_b = M["cheek"].node_tree.nodes["Principled BSDF"]
_b.inputs["Base Color"].default_value = hex_rgba("#D9D9E2"); _b.inputs["Roughness"].default_value = .7
_b.inputs["Emission Color"].default_value = hex_rgba("#D9D9E2"); _b.inputs["Emission Strength"].default_value = .45
M["mouth_dark"] = bpy.data.materials.new("mat_mouth_dark")
M["mouth_dark"].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = hex_rgba("#3A0F1E")
M["mouth_dark"].node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .8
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
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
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
HEAD_ON, HEAD_YAW, HEAD_LEN, HEAD_DZ, HEAD_S = False, -28.0, .95, .27, .80
SMOOTH_ANGLE = math.radians(32)   # biseaux lissés, grandes faces nettes (rendu « Roblox »)

def make(name, bm, mats, split=False, parent=None, smooth=True, mat_fn=None):
    """mats = id palette ; (gauche, droite) + split=True : coupe nette en x=0 (gauche = noir)."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if HEAD_ON:   # tête raccourcie et tournée vers la gauche de la capture (pivot au cou)
        PV = Vector((0, -.35, 0)); Rz = Matrix.Rotation(math.radians(HEAD_YAW), 3, 'Z')
        for v in bm.verts:
            q = v.co - PV; q.y *= HEAD_LEN; q *= HEAD_S
            v.co = PV + Rz @ q + Vector((.10, 0, HEAD_DZ))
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
CAP = dict(res=(640, 950), fov=40, dist=6.1, height=1.95, pitch=9.6, yaw=42.0, shift=(-0.05, 0.0))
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


# ======================================================================= outils supplémentaires
def ell(c, r, seg=12, rings=7, R=None):
    bm = sphere(r, (0, 0, 0), seg=seg, rings=rings)
    return place(bm, c, R)

def loft(stations, bev=0.0, seg=1):
    """stations (y, demi-largeur bas, z bas, z haut, demi-largeur haut) -> enveloppe convexe symétrique en x."""
    pts = []
    for (y, hw, z0, z1, wt) in stations:
        zm = z0 + (z1 - z0) * .45
        for s in (-1, 1):
            pts += [(s * hw * .82, y, z0), (s * hw, y, zm), (s * wt, y, z1)]
    return hull(pts, bev=bev, seg=seg)

def tube(path, radii, n=8, sx=1.0):
    """tube facetté : anneaux perpendiculaires au chemin (plan YZ), enveloppes convexes fusionnées."""
    rings = []
    for i, p in enumerate(path):
        p = Vector(p)
        t = (Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(i - 1, 0)])).normalized()
        u = Vector((1, 0, 0)); v = t.cross(u).normalized()
        r = radii[i]
        rings.append([p + u * r * sx * math.cos(2 * math.pi * k / n) + v * r * math.sin(2 * math.pi * k / n) for k in range(n)])
    return merge(*[hull(a + b) for a, b in zip(rings, rings[1:])])

def claw(base, d, L, w, th=.75, curl=(0, 0, -.06)):
    d = Vector(d).normalized(); up = Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((0, 1, 0))
    s = d.cross(up).normalized(); n = s.cross(d).normalized()
    b = Vector(base); pts = []
    for (a, c) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        pts.append(b + s * a * w / 2 + n * c * w * th / 2)
    pts.append(b + d * L * .5 + n * w * th * .1 + Vector(curl) * .3 + s * 0)
    pts += [b + d * L * .4 + s * w * .42 + n * w * th * .35, b + d * L * .4 - s * w * .42 + n * w * th * .35,
            b + d * L * .4 + s * w * .42 - n * w * th * .35, b + d * L * .4 - s * w * .42 - n * w * th * .35]
    pts.append(b + d * L + Vector(curl))
    return hull(pts, bev=.004, seg=1)

def sym(f):
    return [f(1), f(-1)]

# ======================================================================= CORPS
BODY = ell((0, .30, .84), (.56, .72, .52), seg=12, rings=7)
RUMP = ell((0, .72, .88), (.50, .45, .5), seg=12, rings=7)
make("body_core", merge(BODY), "fur_dark", smooth=False)
make("rump", RUMP, "fur_mid", smooth=False, parent="body_core")
make("chest", ell((0, -.30, .80), (.66, .50, .56), seg=12, rings=7), "fur_dark", smooth=False, parent="body_core")
make("belly", ell((0, -.55, .52), (.44, .46, .30), seg=12, rings=7), "belly", smooth=False, parent="chest")
# épaules rondes
for s, nm in ((1, "shoulder_r"), (-1, "shoulder_l")):
    make(nm, ell((s * .50, -.12, .96), (.38, .46, .42), seg=10, rings=7), "fur_dark", smooth=False, parent="chest")

# ======================================================================= TÊTE (dôme + museau arrondi, ellipsoïdes facettés)
HEAD_ON = True
make("head", merge(ell((0, -.80, .98), (.62, .64, .34), seg=14, rings=8), ell((0, -1.28, .93), (.50, .52, .25), seg=14, rings=8)), "fur_dark", smooth=False, parent="chest")
make("mask", ell((0, -1.08, .90), (.63, .80, .21), seg=16, rings=6), "black_mask", smooth=False, parent="head")
make("lower_jaw", ell((0, -1.08, .38), (.52, .56, .13), seg=16, rings=7), "belly", smooth=False, parent="head")
make("tongue", ell((0, -1.12, .45), (.36, .52, .08), seg=12, rings=6), "mouth_red", smooth=False, parent="lower_jaw")
make("mouth_cavity", ell((0, -1.0, .60), (.42, .56, .10), seg=12, rings=6), "mouth_dark", smooth=False, parent="head")
up_t, lo_t = [], []
for s in (1, -1):
    for (x, y) in ((.40, -.85), (.43, -1.1), (.40, -1.35), (.28, -1.60)):
        up_t.append(claw((s * x, y, .72), (0, 0, -1), .09, .055, curl=(0, 0, 0)))
        lo_t.append(claw((s * (x - .06), y + .05, .45), (0, 0, 1), .07, .05, curl=(0, 0, 0)))
for x in (-.14, 0, .14):
    up_t.append(claw((x, -1.70, .74), (0, 0, -1), .09, .055, curl=(0, 0, 0)))
make("teeth_up", merge(*up_t), "cream", smooth=False, parent="head")
make("teeth_low", merge(*lo_t), "cream", smooth=False, parent="lower_jaw")
for s, k in ((1, "r"), (-1, "l")):
    R = eul(0, 0, s * 20)
    make("eye_" + k, ell((s * .56, -1.12, .95), (.07, .17, .075), seg=10, rings=6, R=R), "eye_orange", smooth=False, parent="mask")
    make("brow_" + k, ell((s * .58, -1.12, 1.05), (.06, .24, .03), seg=10, rings=5, R=eul(s * 22, 0, s * 12)), "black_mask", smooth=False, parent="mask")
    make("pupil_" + k, ell((s * .625, -1.20, .96), (.025, .04, .045), seg=8, rings=5), "black_mask", smooth=False, parent="mask")
    make("cheek_" + k, ell((s * .585, -.68, 1.02), (.05, .26, .095), seg=10, rings=5, R=eul(0, s * 0, s * 8) @ eul(-18 * s, 0, 0)), "cheek", smooth=False, parent="head")

HEAD_ON = False
# ======================================================================= AILERON DORSAL
fin = hull([(-.07, -.80, 1.25), (.07, -.80, 1.25), (-.07, -.0, 1.25), (.07, -.0, 1.25), (-.02, .12, 1.78), (.02, .12, 1.78),
            (-.04, -.45, 1.62), (.04, -.45, 1.62)], bev=.012, seg=1)
make("dorsal_fin", fin, "fur_mid", smooth=False, parent="body_core")

# ======================================================================= QUEUE + NAGEOIRE
path = [(0, .75, .75), (.05, .70, 1.05), (.08, .64, 1.35), (.10, .62, 1.60), (.12, .64, 1.78)]
make("tail", tube(path, (.42, .38, .32, .28, .27), n=8, sx=1.0), "fur_dark", smooth=False, parent="rump")
C = Vector((.12, .64, 1.78))
def px_pt(px, py, depth=6.0):
    """point sur le rayon de la caméra de capture passant par le pixel (px,py)."""
    f = (CAP["res"][1] / 2) / math.tan(math.radians(CAP["fov"]) / 2)
    dx = (px - CAP["res"][0] / 2 + CAP["shift"][0] * CAP["res"][1]) / f
    dy = -(py - CAP["res"][1] / 2 - CAP["shift"][1] * CAP["res"][1]) / f
    R = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()
    d = (R @ Vector((dx, dy, -1))).normalized()
    return CAP["loc"] + d * depth
# aile droite : plaque inclinée vers l'arrière-haut, face rouge au-dessus, bord épais sombre dessous
nR = Vector((.55, 0, .83)); tR = Vector((-.83, 0, .55))
def wingR(y, t, n): return C + Vector((0, y, 0)) + tR * t + nR * n
ptsR = []
for (y, t) in ((-.18, -.30), (-.18, .50), (.45, .52), (1.0, .50), (1.55, .38), (1.62, .12), (1.0, -.06), (.45, -.18)):
    for nn in (-.09, .07): ptsR.append(wingR(y, t, nn * (1 if abs(y) < 1.2 else .6) * (2.0 if nn < 0 else 1)))
wr = hull(ptsR, bev=.008, seg=1)
# aile gauche : se relève vers l'avant-haut
def wingL(y, z, x): return Vector((C.x + x, C.y + y, C.z + z))
ptsL = []
for (y, z) in ((.18, -.25), (.18, .12), (-.05, .22), (-.25, .30), (-.40, .38), (-.45, .22), (-.30, .04), (-.10, -.10)):
    for xx in (-.16, .09): ptsL.append(wingL(y, z, xx * (1 if y > -.2 else .6)))
wl_ = hull(ptsL, bev=.008, seg=1)
BVH["fluke"] = BVHTree.FromBMesh(merge(wr.copy(), wl_.copy()))
make("fluke_r", wr, ("fur_dark", "red"), parent="tail", smooth=False, mat_fn=lambda p, c: 1 if p.normal.dot(nR) > .55 else 0)
make("fluke_l", wl_, ("fur_dark", "red"), parent="tail", smooth=False, mat_fn=lambda p, c: 1 if p.normal.x > .45 else 0)
def vein_px(name, target, pix, mat, w=.03, parent=None):
    pts = [px_pt(*p) for p in pix]
    hits = []
    tree = BVH[target]
    for a_, b_ in zip(pts, pts[1:]):
        for k in range(6):
            p = Vector(a_).lerp(b_, k / 6); d = (p - CAP["loc"]).normalized()
            loc, nor, _, _ = tree.ray_cast(CAP["loc"], d)
            if loc is not None: hits.append((loc + nor * .008, nor))
    parts = []
    for (a, na), (b, nb) in zip(hits, hits[1:]):
        n = (na + nb).normalized(); t = b - a; L = t.length
        if L < 1e-4 or L > .3: continue
        t.normalize(); s = n.cross(t).normalized()
        bm = block((w, .016, L + w * .8), bev=0)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, Matrix((s, n, t)).transposed()))
    if parts: make(name, merge(*parts), mat, parent=parent, smooth=False)
vein_px("fluke_line", "fluke", [(405, 235), (425, 262), (457, 312), (490, 306), (540, 303), (600, 298), (645, 292)], "yellow", w=.035, parent="fluke_r")


# ======================================================================= PATTES
def leg(s, y, tag, bandz=.42):
    x = s * .52 if abs(s) == 1 else (s * .5 if abs(s) < 1.5 else s * .52)
    make("leg_%s" % tag, ell((x, y, .60), (.33, .35, .46), seg=12, rings=7), "fur_dark", smooth=False, parent="chest")
    bl = ell((x, y, bandz), (.42, .44, .30) if tag == 'fr' else (.38, .40, .22), seg=12, rings=6)
    make("band_%s" % tag, bl, "red", smooth=False, parent="leg_%s" % tag)
    paw = [ell((x, y - .18, .19), (.32, .43, .19), seg=10, rings=6)]
    for dx in (-.17, 0, .17):
        paw.append(ell((x + dx, y - .52, .15), (.12, .16, .11), seg=8, rings=5))
    make("paw_%s" % tag, merge(*paw), "fur_dark", smooth=False, parent="leg_%s" % tag)
    if abs(s) < .9: return
    cl = [claw((x + dx, y - .64, .20), (0, -.8, -.45 if abs(dx) > .1 else -.38), .22 if dx == 0 else .19, .15) for dx in (-.17, 0, .17)]
    make("claws_%s" % tag, merge(*cl), "cream", smooth=False, parent="paw_%s" % tag)
leg(1.55, -.30, "fr", .52); leg(-1.15, -.55, "fl")
leg(.68, .35, "hr", .42); leg(-.68, .35, "hl", .42)

# chevrons jaunes des bandes (tracés en pixels de la capture, projetés sur la bande)
BVH_ok = True
vein_px("chev_fr", "band_fr", [(352, 621), (385, 611), (417, 603), (452, 621), (487, 637), (508, 610)], "yellow", w=.07, parent="band_fr")
vein_px("chev_fl", "band_fl", [(140, 590), (190, 600), (230, 603), (252, 610)], "yellow", w=.05, parent="band_fl")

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "orque_dino_magma.blend"))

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
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=1500); gb.to_mesh(gm); gb.free()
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
