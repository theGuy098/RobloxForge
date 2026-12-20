# Oni 03 (oni rouge aux tambours) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 03_oni_tambours.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_03_oni_tambours")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec + 2 teintes lues sur la capture)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

PALETTE = list(spec["palette"]) + [
    {"id": "tomoe_yellow", "hex": "#F3D66A", "finish": "matte"},   # tomoe des tambours, yeux, médaillon (capture)
    {"id": "rod_brown", "hex": "#7A3B22", "finish": "matte"},      # arc qui porte les tambours (capture)
]
COLOR_FIX = {"violet": "#575392"}   # violet du spec trop sombre sous l'éclairage de la capture
PALETTE = [dict(c, hex=COLOR_FIX.get(c["id"], c["hex"])) for c in PALETTE]
M = {}
for c in PALETTE:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "metal": b.inputs["Metallic"].default_value = .75
    if c["finish"] == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = 1.0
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
    R = Matrix(((1, 0, 0), (0, 0, 1), (0, 1, 0))) if y1 > y0 else Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
    bmesh.ops.transform(bm, matrix=R.to_4x4(), verts=bm.verts)
    chamfer(bm, bev, seg)
    return place(bm, (x, (y0 + y1) / 2, z))

def annulus_y(r_in, r_out, y0, y1, x, z, n=24, bev=.0, seg=2):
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

def ovoid(a, b, rw, rd, seg=14, rings=9, roll_axis=None):
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = sphere((rw, rd, L / 2), (0, 0, 0), seg=seg, rings=rings)
    up = Vector((0, 0, 1)) if roll_axis is None else Vector(roll_axis)
    return place(bm, (a + b) / 2, frame(a, b, up))

def axis_frame(axis):
    ax = Vector(axis).normalized(); ref = Vector((0, 0, 1)) if abs(ax.z) < .9 else Vector((1, 0, 0))
    x = ref.cross(ax).normalized(); z = x.cross(ax)
    return Matrix((x, ax, z)).transposed()

def ring_on(center, axis, r_in, r_out, thick, n=20, bev=.008):
    bm = annulus_y(r_in, r_out, -thick / 2, thick / 2, 0, 0, n=n, bev=bev, seg=1)
    return place(bm, center, axis_frame(axis))

def drum_on(center, axis, r1, r2, length, n=10, bev=.02):
    """Tronc de cône plein d'axe quelconque (bracelet, rouleau) : r1 au début, r2 à la fin."""
    bm = cyl_y(r1, r2, -length / 2, length / 2, 0, 0, n=n, bev=bev, seg=1)
    return place(bm, center, axis_frame(axis))

def tube(pts, radii, n=8, up=(0, 0, 1), flat=1.0):
    """Tube effilé le long d'une polyligne (cornes, arc, queue). rayon 0 = pointe. flat = aplatissement."""
    pts = [Vector(p) for p in pts]; N = len(pts); bm = bmesh.new(); rings = []
    nrm = None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, N - 1)] - pts[max(i - 1, 0)]).normalized()
        if nrm is None:
            u = Vector(up); nrm = (u - t * u.dot(t)).normalized()
        else:
            nrm = (nrm - t * nrm.dot(t)).normalized()
        bi = t.cross(nrm)
        r = radii[i]
        if r <= 1e-5:
            rings.append([bm.verts.new(p)]); continue
        rings.append([bm.verts.new(p + nrm * (r * math.cos(2 * math.pi * k / n)) + bi * (r * flat * math.sin(2 * math.pi * k / n))) for k in range(n)])
    for A, B in zip(rings, rings[1:]):
        if len(A) == 1 and len(B) == 1: continue
        if len(A) == 1:
            for k in range(n): bm.faces.new((A[0], B[k], B[(k + 1) % n]))
        elif len(B) == 1:
            for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[0]))
        else:
            for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    for R in (rings[0], rings[-1]):
        if len(R) > 2: bm.faces.new(R)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def shard(base, tip, w, th, side=None, mid=.45, bulge=1.0):
    """Éclat de crinière : losange épais tendu de base à tip (largeur w, épaisseur th)."""
    base, tip = Vector(base), Vector(tip); d = (tip - base)
    s = Vector(side).normalized() if side else d.cross(Vector((0, 0, 1))).normalized()
    nz = d.normalized().cross(s).normalized()
    m = base + d * mid
    pts = [base + s * w * .35, base - s * w * .35, m + s * w * .5 * bulge, m - s * w * .5 * bulge, tip,
           base + nz * th, m + nz * th * .8, base - nz * th * .3, m - nz * th * .4]
    return hull(pts)

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def mirror(bm_fn):
    """Construit une pièce symétrique : bm_fn(s) pour s = -1 et +1."""
    return merge(bm_fn(-1), bm_fn(1))

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)

def make(name, bm, mats, split=False, parent=None, smooth=True, mat_fn=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    BVH[name] = BVHTree.FromBMesh(bm)
    center = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-center, verts=bm.verts)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ids = list(mats) if isinstance(mats, (tuple, list)) else [mats]
    for i in ids: me.materials.append(M[i])
    for p in me.polygons:
        c = p.center + center
        if mat_fn: p.material_index = mat_fn(p, c)
    if smooth:
        me.shade_smooth(); me.set_sharp_from_angle(angle=SMOOTH_ANGLE)
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= caméra de la capture
# Cadrage résolu sur reference.jpg (640x950) par moindres carrés sur des repères symétriques
# (tambours, cornes, bracelets, poings, épaules) : caméra au-dessus des épaules, plongée de 12°,
# décalée de 28° côté +X (on voit le flanc gauche du monstre et le fût rouge des tambours à droite).
CAP = dict(res=(640, 950), fov=40, dist=8.69, height=3.54, pitch=12.0, yaw=28.2, shift=(-0.049, 0.059))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))

def cap_dir_to(p):
    return (Vector(p) - CAP["loc"]).normalized()

def project(target, p, direction=None):
    """Point de la surface de `target` vu depuis la caméra (ou le long de `direction`)."""
    p = Vector(p)
    if direction is None: o, d = CAP["loc"], cap_dir_to(p)
    else: d = Vector(direction).normalized(); o = p - d * 2.0
    loc, nor, _, _ = BVH[target].ray_cast(o, d)
    return loc, nor

def vein(name, target, pts, w=.03, th=.018, direction=None, lift=.007):
    """Bande (liseré, spirale, clé) projetée sur `target`, en sous-segments denses."""
    dense = []
    for a_, b_ in zip(pts, pts[1:]):
        a_, b_ = Vector(a_), Vector(b_)
        for t_ in range(4): dense.append(a_.lerp(b_, t_ / 4))
    dense.append(Vector(pts[-1]))
    hits = []
    for p in dense:
        loc, nor = project(target, p, direction)
        if loc is None: print("veine hors cible", name, tuple(p)); continue
        hits.append((loc + nor * lift, nor))
    parts = []
    for (a, na), (b, nb) in zip(hits, hits[1:]):
        n = (na + nb).normalized(); t = (b - a); L = t.length
        if L < 1e-4: continue
        t.normalize(); s = n.cross(t).normalized()
        R = Matrix((s, n, t)).transposed()
        bm = block((w, th, L + w * .9), bev=0)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, R))
    return merge(*parts) if parts else None

R_, RD, WH, GO, BK = "red_body", "red_dark", "white_horn", "gold", "black_band"

# ======================================================================= TORSE : masse trapue très large, pectoraux, ventre, trapèzes
torso = merge(
    sphere((.95, .58, .62), (0, .05, 2.05), seg=16, rings=10),
    sphere((.62, .46, .44), (0, -.14, 1.76), seg=14, rings=8),                  # ventre
    sphere((.78, .50, .32), (0, .08, 2.46), seg=14, rings=8),                   # trapèzes / nuque
    mirror(lambda s: sphere((.44, .24, .30), (s * .38, -.36, 2.20), seg=12, rings=7)),   # pectoraux (peu bombés)
    sphere((.40, .14, .30), (0, -.50, 1.78), seg=10, rings=6),                          # sangle abdominale
)
SHADE = lambda p, c: 1 if p.normal.z < -.30 else 0     # faces tournées vers le bas : rouge sombre (ombres de la capture)
make("torso_core", torso, (R_, RD), mat_fn=SHADE)
make("shoulders", mirror(lambda s: sphere((.44, .44, .40), (s * 1.16, .0, 2.22), seg=14, rings=9)), (R_, RD), parent="torso_core", mat_fn=SHADE)

# ======================================================================= CEINTURE, MÉDAILLON, PAGNE, BAS VIOLET, QUEUE
BZ, BY = 1.52, -.02
make("belt", block((1.34, .98, .15), (0, BY, BZ), bev=.06, seg=2), GO, parent="torso_core")

def tomoe_bm(r, y=0.0, th=.012, rot=0.0, arms=3):
    """Tomoe : moyeu + 3 bras courbes qui s'élargissent vers l'extérieur, dans le plan XZ (face -Y), centré en (0, y, 0)."""
    parts = []
    def P(u, v): return Vector((u, y, v))
    hub = [(r * .28 * math.cos(2 * math.pi * k / 12), r * .28 * math.sin(2 * math.pi * k / 12)) for k in range(12)]
    parts.append(hull([P(u, v) for u, v in hub] + [P(u, v) + Vector((0, th, 0)) for u, v in hub]))
    for a in range(arms):
        ph = rot + a * 2 * math.pi / arms
        L, Rr = [], []
        for i in range(9):
            s = i / 8; rho = r * (.10 + .74 * s); ang = ph + s * 1.35
            w = r * (.20 + .40 * s * s)
            c = (rho * math.cos(ang), rho * math.sin(ang)); tg = (-math.sin(ang), math.cos(ang))
            L.append((c[0] + tg[0] * w * .5, c[1] + tg[1] * w * .5)); Rr.append((c[0] - tg[0] * w * .5, c[1] - tg[1] * w * .5))
        for i in range(8):
            quad = [L[i], L[i + 1], Rr[i + 1], Rr[i]]
            parts.append(hull([P(u, v) for u, v in quad] + [P(u, v) + Vector((0, th, 0)) for u, v in quad]))
        ang = ph + 1.35; rho = r * .84; c = (rho * math.cos(ang), rho * math.sin(ang)); rr = r * .27   # bout arrondi du bras
        blob = [(c[0] + rr * math.cos(2 * math.pi * k / 10), c[1] + rr * math.sin(2 * math.pi * k / 10)) for k in range(10)]
        parts.append(hull([P(u, v) for u, v in blob] + [P(u, v) + Vector((0, th, 0)) for u, v in blob]))
    return merge(*parts)

MED = Vector((0, BY - .52, BZ))
make("belt_medal", place(merge(cyl_y(.19, .19, -.03, .07, 0, 0, n=16, bev=.025, seg=1),
                               block((.10, .08, .26), (0, .02, -.16), bev=.02, seg=1, taper=(1, 1))), MED), GO, parent="belt")
make("belt_gem", place(cyl_y(.13, .13, -.045, .0, 0, 0, n=16), MED), "halo_dark", parent="belt_medal", smooth=False)
make("belt_tomoe", place(tomoe_bm(.12, y=-.058), MED), "tomoe_yellow", parent="belt_gem", smooth=False)

OCT = [(math.cos(math.radians(22.5 + 45 * i)), math.sin(math.radians(22.5 + 45 * i))) for i in range(8)]
# pagne : 10 panneaux sarcelle évasés sertis dans un cadre doré
SK_T, SK_B = BZ - .06, 1.16
panels, frames = [], []
def ring_pt(a, r, z, ry):
    return Vector((r * math.cos(a), BY + r * ry * math.sin(a), z))
for k in range(10):
    a0 = math.radians(-90 + (k - .5) * 36); a1 = math.radians(-90 + (k + .5) * 36)
    for (bucket, inset, out) in ((frames, 0.0, .0), (panels, 1.0, .03)):
        aa0, aa1 = a0 + math.radians(5 * inset + .3), a1 - math.radians(5 * inset + .3)
        zt, zb = SK_T - .03 * inset, SK_B + .07 * inset
        rt, rb = .66 + out, .92 + out
        q = [ring_pt(aa0, rt, zt, .74), ring_pt(aa1, rt, zt, .74), ring_pt(aa1, rb, zb, .78), ring_pt(aa0, rb, zb, .78)]
        qi = [Vector((p.x * .88, BY + (p.y - BY) * .88, p.z)) for p in q]
        bucket.append(hull(q + qi))
# baguettes dorées verticales du panneau central (sous le médaillon)
for dx in (-.07, .07):
    frames.append(segment((dx, BY - .70, SK_T - .12), (dx * 1.25, BY - .90, SK_B + .06), .045, .03, bev=.008, seg=1))
make("loin_skirt_frame", merge(*frames), GO, parent="belt", smooth=False)
make("loin_skirt", merge(*panels), "teal", parent="loin_skirt_frame", smooth=False)

# bas violet bouffant + queue en pointe vers le bas
make("skirt_flap", merge(hull([(x * .90, BY + y * .68, 1.16) for x, y in OCT] + [(x * 1.02, BY + .02 + y * .78, .96) for x, y in OCT]
                              + [(x * .90, BY + .06 + y * .70, .72) for x, y in OCT], bev=.02, seg=1)), "violet", parent="loin_skirt")
make("skirt_flap_trim", vein("skirt_flap_trim", "skirt_flap", [(-.70, 0, 1.06), (-.45, 0, .97), (-.15, 0, 1.0), (.1, 0, .93), (.3, 0, .96)],
                             w=.035, direction=(0, 1, 0)), GO, parent="skirt_flap", smooth=False)
# lambeau en pointe qui pend sous le bas violet (remplace les pieds)
make("tail_float", hull([(-.34, BY - .30, .86), (.30, BY - .26, .86), (-.30, BY + .14, .86), (.30, BY + .16, .86),
                         (-.30, BY - .16, .56), (.12, BY - .14, .52), (-.22, BY + .08, .54), (-.12, BY - .02, .22), (-.02, BY - .06, .24)], bev=.03, seg=1),
     "violet", parent="skirt_flap")

# ======================================================================= CORDON DORÉ torsadé en bandoulière (épaule gauche +X -> hanche droite -X)
rope_path = [(.88, -.45, 2.50), (.55, -.62, 2.30), (.18, -.70, 2.08), (-.20, -.68, 1.87), (-.50, -.60, 1.70), (-.74, -.45, 1.60)]
rp = []
for a, b in zip(rope_path, rope_path[1:]):
    for t in range(5): rp.append(Vector(a).lerp(Vector(b), t / 5))
rp.append(Vector(rope_path[-1]))
surf = []
for p in rp:
    loc, nor = project("torso_core", (p.x, -1.5, p.z), (0, 1, 0))
    surf.append((loc + nor * .05) if loc else p)
links = []
for i, (a, b) in enumerate(zip(surf, surf[1:])):
    u = (b - a).normalized()
    links.append(segment(a - u * .035, b + u * .035, .15, .10, bev=.02, seg=1, up=Vector((0, -1, 0)), roll=(35 if i % 2 else -35)))
make("sash", merge(*links), GO, parent="torso_core", smooth=False)

# ======================================================================= ORNEMENTS DORÉS en clé sur le devant des épaules
for s, nm in ((-1, "shoulder_key_r"), (1, "shoulder_key_l")):
    bar = [(s * .80, 0, 2.52), (s * .80, 0, 2.08)]
    hook = [(s * .80, 0, 2.52), (s * 1.02, 0, 2.52), (s * 1.02, 0, 2.36), (s * .90, 0, 2.36), (s * .90, 0, 2.43)]
    make(nm, merge(vein(nm, "torso_core", bar, w=.075, direction=(0, 1, 0)),
                   vein(nm, "shoulders", hook, w=.06, direction=(0, 1, 0))), GO, parent="shoulders", smooth=False)

# ======================================================================= BRAS : biceps, coude, bracelet noir cerclé d'or, poing à griffes blanches
# Pose de la capture (asymétrique) : le bras droit (-X) s'écarte, avant-bras vers l'extérieur et le bas ;
# le bras gauche (+X) pend, avant-bras vers le bas et l'intérieur. Les deux poings pendent sous le bracelet.
ARMS = {
    "r": dict(s=-1, sh=(-1.12, .02, 2.25), el=(-.94, -.34, 1.52), wr=(-1.36, -.56, 1.86), fist_dir=(-.05, -.15, -1.0), claw_side=(-.55, -.85, 0), claw_in=(0, 0, 1)),
    "l": dict(s=1, sh=(1.12, .02, 2.25), el=(1.56, .14, 2.12), wr=(1.32, -.20, 1.54), fist_dir=(-.20, -.45, -1.0), claw_side=(-.35, -.94, 0), claw_in=(-1, 0, 0)),
}
for k, A in ARMS.items():
    s = A["s"]; sh, el, wr = Vector(A["sh"]), Vector(A["el"]), Vector(A["wr"])
    make("upper_arm_" + k, ovoid(sh, el + (el - sh).normalized() * .05, .36, .34), (R_, RD), parent="shoulders", mat_fn=SHADE)
    make("elbow_" + k, sphere((.28, .28, .28), el, seg=12, rings=8), R_, parent="upper_arm_" + k)
    u = (wr - el).normalized()
    c0 = wr - u * .46; c1 = wr
    make("armband_" + k, drum_on((c0 + c1) / 2, u, .37, .39, (c1 - c0).length, n=10, bev=.02), BK, parent="elbow_" + k)
    make("armband_gold_" + k, merge(ring_on(c0 + u * .04, u, .2, .41, .09, n=10, bev=.015),
                                    ring_on(c1 - u * .045, u, .2, .43, .10, n=10, bev=.015)), GO, parent="armband_" + k)
    # crosses dorées (spirales) sur la face visible du bracelet
    tree_name = "armband_" + k
    side = Vector((s, -.35, 0)).normalized(); upv = u.cross(side).normalized()
    sp = []
    for (off, sgn) in ((-.35, 1), (.35, -1)):
        cc = (c0 + c1) / 2 + side.cross(u).normalized() * off * .0 + upv * off * .55
        pts = []
        for i in range(11):
            ang = math.radians(90 + i * 33) * sgn
            rr = .14 * (1 - i * .06)
            pts.append(cc + side * .4 + (u * math.cos(ang) + upv * math.sin(ang)) * rr)
        pts.append(pts[0] + u * .12)
        sp.append(vein("armband_swirl_" + k, tree_name, pts, w=.032, direction=-side))
    sp = [b for b in sp if b]
    if sp: make("armband_swirl_" + k, merge(*sp), GO, parent="armband_" + k, smooth=False)
    # main : grosse paume qui pend sous le poignet, 4 doigts empilés repliés vers l'avant, griffes blanches
    fd = Vector(A["fist_dir"]).normalized()
    top = wr + fd * .02; bot = top + fd * (.70 if k == "r" else .80)
    make("fist_" + k, ovoid(top - fd * .05, bot, .31, .30, seg=12, rings=8), R_, parent="armband_" + k)
    fwd = Vector(A["claw_side"]).normalized()
    claws, fingers = [], []
    for i in range(4):
        c = top + fd * (.26 + i * .125)
        inner = Vector(A["claw_in"])
        base = c + fwd * .27 + inner * .08
        fingers.append(segment(c + fwd * .05, base + fwd * .06, .19, .14, bev=.05, seg=2, up=fd))
        p0 = base + fwd * .07
        tip = p0 + fwd * .10 + inner * .10 + Vector((0, 0, -.06))
        claws.append(hull([p0 + Vector((0, 0, .05)), p0 + Vector((0, 0, -.05)), p0 + inner * .09 + Vector((0, 0, .05)),
                           p0 + inner * .09 + Vector((0, 0, -.05)), p0 - fwd * .06 + Vector((0, 0, .04)), p0 - fwd * .06 + inner * .09, tip]))
    if k == "r":   # pouce griffu près du poignet, côté intérieur
        tb = top + fd * .10 + Vector((.17, -.10, 0))
        fingers.append(segment(tb - Vector((.08, -.05, 0)), tb + Vector((.06, -.10, .02)), .13, .12, bev=.04, seg=2))
        claws.append(hull([tb + Vector((.05, -.12, .06)), tb + Vector((.05, -.12, -.04)), tb + Vector((.12, -.06, .06)),
                           tb + Vector((.12, -.06, -.04)), tb + Vector((.16, -.20, .10))]))
    make("fingers_" + k, merge(*fingers), R_, parent="fist_" + k)
    make("claws_" + k, merge(*claws), WH, parent="fist_" + k, smooth=False)

# ======================================================================= TÊTE basse et avancée entre les épaules
HEAD_DZ = .06     # tête relevée après comparaison
_n0 = len(OBJ)
HC = Vector((0, -.52, 2.80))
hy = -.80     # plan du visage
make("head", merge(sphere((.25, .27, .27), HC - Vector((0, 0, .06)), seg=14, rings=9),
                   sphere((.21, .16, .15), (0, hy + .17, 2.52), seg=10, rings=6)), R_, parent="torso_core")
# masse blanche du front et des cheveux (laisse un V rouge sombre entre les sourcils)
make("brow", mirror(lambda s: hull([(s * .015, hy + .02, 3.00), (s * .31, hy + .10, 3.02), (s * .36, hy + .16, 2.78),
                                     (s * .05, hy + .0, 2.82), (s * .24, hy + .05, 2.74), (s * .06, hy + .32, 3.14), (s * .30, hy + .30, 3.10),
                                     (s * .34, hy + .30, 2.86)], bev=.012, seg=1)),
     WH, parent="head")
make("face_v", hull([(-.045, hy + .0, 2.86), (.045, hy + .0, 2.86), (0, hy - .04, 2.64), (-.09, hy + .05, 2.72), (.09, hy + .05, 2.72),
                     (0, hy + .14, 2.66)]), RD, parent="head")
for s, k in ((-1, "r"), (1, "l")):
    make("eye_" + k, hull([(s * .04, hy - .03, 2.76), (s * .23, hy + .05, 2.73), (s * .22, hy + .07, 2.655), (s * .06, hy - .02, 2.69),
                           (s * .05, hy + .06, 2.76), (s * .22, hy + .12, 2.70)]), "tomoe_yellow", parent="head", smooth=False)
    make("eye_slit_" + k, hull([(s * .09, hy - .035, 2.735), (s * .20, hy + .025, 2.708), (s * .09, hy + .0, 2.735), (s * .20, hy + .06, 2.708),
                                (s * .09, hy - .035, 2.752), (s * .20, hy + .025, 2.725)]), "eye_dark", parent="head", smooth=False)
    # pommettes blanches en éclats sous les yeux
    make("cheek_" + k, hull([(s * .08, hy + .03, 2.64), (s * .26, hy + .12, 2.66), (s * .30, hy + .16, 2.56), (s * .12, hy + .05, 2.58),
                             (s * .26, hy + .25, 2.62)]), WH, parent="head", smooth=False)
# gueule ouverte, crocs, barbe en éclats
make("mouth", block((.24, .12, .15), (0, hy + .0, 2.50), bev=.025, seg=1), "eye_dark", parent="head")
make("mouth_in", block((.20, .06, .08), (0, hy - .035, 2.48), bev=.01, seg=1), "mouth_red", parent="mouth")
fangs = []
for s in (-1, 1):
    fangs.append(hull([(s * .06, hy - .06, 2.58), (s * .11, hy - .05, 2.58), (s * .085, hy - .075, 2.48), (s * .085, hy + .0, 2.58)]))
    fangs.append(hull([(s * .02, hy - .07, 2.42), (s * .08, hy - .06, 2.42), (s * .05, hy - .085, 2.53), (s * .05, hy + .0, 2.42)]))
make("fangs", merge(*fangs), WH, parent="mouth", smooth=False)
make("whiskers", mirror(lambda s: merge(
    hull([(s * .14, hy + .02, 2.62), (s * .22, hy + .05, 2.62), (s * .46, hy + .20, 2.52), (s * .16, hy + .02, 2.52), (s * .2, hy + .12, 2.58)]),
    hull([(s * .14, hy + .04, 2.44), (s * .26, hy + .10, 2.46), (s * .34, hy + .18, 2.30), (s * .18, hy + .08, 2.36)]))), WH, parent="head", smooth=False)
make("beard", merge(hull([(-.15, hy + .02, 2.42), (.15, hy + .02, 2.42), (-.08, hy + .0, 2.32), (.08, hy + .0, 2.32), (0, hy + .02, 2.24),
                          (-.15, hy + .14, 2.42), (.15, hy + .14, 2.42), (0, hy + .12, 2.26)])), WH, parent="head", smooth=False)
# cornes en croissant : sortent des tempes, ventre vers l'extérieur, pointe qui revient vers l'intérieur
for s, k in ((-1, "r"), (1, "l")):
    make("horn_" + k, tube([(s * .22, hy + .22, 2.84), (s * .31, hy + .18, 2.98), (s * .34, hy + .15, 3.12), (s * .31, hy + .13, 3.25), (s * .23, hy + .12, 3.37)],
                           [.11, .10, .08, .05, 0], n=7), WH, parent="head")
# crinière : grandes plaques blanches facettées, étagées, qui partent vers l'extérieur et l'arrière
def plate(base, tip, h, w, drop=0.0):
    """Plaque de crinière épaisse : base (sur la tête), tip (bout tronqué), h = hauteur verticale, w = épaisseur."""
    base, tip = Vector(base), Vector(tip); d = tip - base
    side = d.cross(Vector((0, 0, 1))).normalized()
    m = base + d * .6
    return hull([base + Vector((0, 0, h * .5)), base - Vector((0, 0, h * .5)), base + side * w, base - side * w,
                 m + Vector((0, 0, h * .45)) + side * w * .3, m - Vector((0, 0, h * .45 + drop)), m + side * w * .8, m - side * w * .8,
                 tip + Vector((0, 0, h * .18)), tip - Vector((0, 0, h * .12 + drop * .5))])
def mane_side(s):
    return merge(
        plate((s * .24, -.46, 2.90), (s * .80, .22, 2.92), .26, .11),
        plate((s * .26, -.52, 2.76), (s * 1.00, .26, 2.70), .32, .12, drop=.04),
        plate((s * .28, -.58, 2.60), (s * .94, .10, 2.52), .30, .11, drop=.04),
        plate((s * .28, -.62, 2.48), (s * .82, -.06, 2.40), .28, .10),
        plate((s * .10, -.40, 2.96), (s * .36, .30, 3.02), .18, .09))
make("mane", merge(mane_side(-1), mane_side(1)), WH, parent="head", smooth=False)
HEAD_TURN = Matrix.Translation((.15, -.30, 2.80)) @ Matrix.Rotation(math.radians(-10), 4, 'Z') @ Matrix.Translation((0, .30, -2.80))
for _nm in list(OBJ)[_n0:]:
    ob = OBJ[_nm][0]; ob.location.z += HEAD_DZ
    ob.matrix_world = HEAD_TURN @ ob.matrix_basis

# ======================================================================= HALO : anneau brun derrière la tête, trois tambours rouges à face dorée
# ellipse (a=1.32, b=1.25) centrée à z=2.34, dans un plan penché vers l'arrière (haut plus reculé)
RA, RB, RZ = 1.30, 1.25, 2.36
def arc_pt(deg):
    a = math.radians(deg); z = RZ + RB * math.sin(a)
    return Vector((RA * math.cos(a), .30 + .40 * (z - 2.53), z))
arc = list(range(-12, 193, 6))
make("halo_ring", tube([arc_pt(d) for d in arc], [.07] * len(arc), n=8, up=(0, 1, 0)), "rod_brown", parent="torso_core")
make("halo_collars", merge(*[drum_on(arc_pt(d), (arc_pt(d + 1) - arc_pt(d - 1)), .095, .095, .11, n=8, bev=.015) for d in (60, 120)]),
     GO, parent="halo_ring")
DR = .345
for nm, deg, turn in (("top", 90, 0), ("l", 33, 25), ("r", 147, -25)):
    c = arc_pt(deg) + Vector((0, -.10, 0))
    Rd = eul(0, 0, turn)
    make("halo_drum_" + nm, place(cyl_y(DR * 1.03, DR * 1.03, .0, .30, 0, 0, n=16, bev=.06, seg=2), c, Rd), R_, parent="halo_ring")
    make("halo_disc_" + nm, place(annulus_y(DR * .66, DR * .97, -.05, .03, 0, 0, n=16, bev=.018), c, Rd), GO, parent="halo_drum_" + nm)
    make("halo_inner_" + nm, place(cyl_y(DR * .68, DR * .68, -.03, .02, 0, 0, n=16), c, Rd), "halo_dark", parent="halo_disc_" + nm, smooth=False)
    make("halo_tomoe_" + nm, place(tomoe_bm(DR * .64, y=-.042, rot=math.radians(20)), c, Rd), "tomoe_yellow", parent="halo_inner_" + nm, smooth=False)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "oni_tambours.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.86, 0.84, 0.86, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.25, 0.53, 0.73, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=400); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 200
chk.inputs["Color1"].default_value = (.085, .10, .15, 1); chk.inputs["Color2"].default_value = (.10, .115, .17, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.8; sun.color = (1.0, .92, .85); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(38), math.radians(0), math.radians(-35))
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
