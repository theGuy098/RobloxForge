# Dinosaure champignon (fiche 07) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 07_dino_champignon.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
#   vues : capture (même cadrage que reference.jpg), face, profil, dessus, trois_quarts
#
# Lecture de la capture : le monstre est vu de trois-quarts avant, côté +X (la tête part vers la gauche de l'image
# et vers la caméra). C'est un dino trapu sur deux grosses pattes arrière (pied à 3 griffes) avec deux petits bras
# repliés (main à 2 griffes) ; la crête porte trois chapeaux de champignon ondulés, inclinés vers la caméra.
# Méthode : la caméra de la capture est créée d'abord ; les pièces sont construites en coordonnées monde
# (regard -Y, Z en haut, pieds à z=0), certaines positions étant dé-projetées depuis des pixels de la capture.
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
coll = bpy.data.collections.new("monster_07_dino_champignon")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec + nuances lues sur la capture)
def hex_lin(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
def new_mat(mid, hexa, finish, emit=1.0):
    m = bpy.data.materials.new("mat_" + mid)
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_lin(hexa)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .45, "metal": .3, "emissive": .6}[finish]
    if finish == "metal": b.inputs["Metallic"].default_value = .75
    if finish == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    M[mid] = m
    return m

EMIT = {"mouth_glow": 1.0, "eye_yellow": 1.0}
SHOWN = {"fur_dark": "#56205A", "fur_light": "#642868"}   # teinte affichée corrigée pour retrouver la capture (signalée dans le rapport)
for c in spec["palette"]:
    new_mat(c["id"], SHOWN.get(c["id"], c["hex"]), c["finish"], EMIT.get(c["id"], 1.0))
# nuances visibles sur la capture, absentes de la palette
new_mat("gum_pink", "#C08AAE", "matte")       # mâchoire inférieure mauve-rose
new_mat("eye_black", "#1C0C22", "matte")      # contour d'œil et pupille
new_mat("stem_dark", "#6F8F24", "glossy")     # haut des jupes, à l'ombre du chapeau
new_mat("sparkle", "#F0E6FF", "emissive", 2.0)  # petite étincelle sur la croupe

# ======================================================================= caméra de la capture (créée d'abord : sert à placer les pièces)
# reference.jpg 640x950 : horizon à v=255 -> inclinaison 9.6° pour un champ vertical de 40°.
# Lacet 50° : caméra côté +X, en avant du monstre. Origine du monde = point du sol vu en (345, 717)
# (milieu des deux pieds). Hauteur 2.2 m : les chapeaux affleurent l'horizon.
CAP = dict(res=(640, 950), fov=40, height=2.2, pitch=9.6, yaw=50.0, ground_px=(345, 717), shift=(0.0, 0.0))
W_, H_ = CAP["res"]
F_ = (H_ / 2) / math.tan(math.radians(CAP["fov"] / 2))
R_CAM = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()

def _dir(u, v):
    return (R_CAM @ Vector(((u - W_ / 2) / F_, -(v - H_ / 2) / F_, -1.0))).normalized()

_d0 = _dir(*CAP["ground_px"]); _t0 = CAP["height"] / -_d0.z
CAP["loc"] = Vector((0, 0, CAP["height"])) - Vector((_d0.x * _t0, _d0.y * _t0, 0))
CAM_FWD = R_CAM @ Vector((0, 0, -1))
CAM_RIGHT = R_CAM @ Vector((1, 0, 0))

def ray(u, v):
    return CAP["loc"], _dir(u, v)

def P(uv, x0):
    """Point 3D vu au pixel uv de la capture, sur le plan latéral x = x0."""
    o, d = ray(*uv); t = (x0 - o.x) / d.x; return o + d * t

def G(uv, z0=0.0):
    o, d = ray(*uv); t = (z0 - o.z) / d.z; return o + d * t

def cap_dir_to(p):
    return (Vector(p) - CAP["loc"]).normalized()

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
    """Bloc chanfreiné. taper = échelle XY du dessus, bottom = échelle XY du dessous."""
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
    """Bloc tendu de a à b (section w x d)."""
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
    bmesh.ops.scale(bm, vec=Vector(r) if hasattr(r, "__len__") else Vector((r, r, r)), verts=bm.verts)
    return place(bm, loc)

def ovoid(a, b, rw, rd, seg=10, rings=7, roll_axis=None):
    """Volume ovoïde tendu de a à b, demi-sections rw x rd."""
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = sphere((rw, rd, L / 2), (0, 0, 0), seg=seg, rings=rings)
    up = Vector((0, 0, 1)) if roll_axis is None else Vector(roll_axis)
    return place(bm, (a + b) / 2, frame(a, b, up))

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def claw(base, tip, r, n=5, bend=Vector((0, 0, -1)), bend_amt=.25):
    """Griffe / croc : cône facetté légèrement courbé de base vers tip (rayon de base r)."""
    base, tip = Vector(base), Vector(tip); L = (tip - base).length
    mid = base.lerp(tip, .5) + bend * L * bend_amt * .5
    bm = bmesh.new(); rings = []
    for (c, rr) in ((base, r), (mid, r * .72)):
        ax = (tip - base).normalized()
        ref = Vector((0, 0, 1)) if abs(ax.z) < .9 else Vector((1, 0, 0))
        x = ref.cross(ax).normalized(); y = ax.cross(x)
        rings.append([bm.verts.new(c + (x * math.cos(2 * math.pi * k / n) + y * math.sin(2 * math.pi * k / n)) * rr) for k in range(n)])
    t = bm.verts.new(tip)
    A, B = rings
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((A[k], A[j], B[j], B[k])); bm.faces.new((B[k], B[j], t))
    bm.faces.new(list(reversed(A)))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def blade(pts, w0, w1, th, up=Vector((0, 0, 1))):
    """Lame facettée le long d'une polyligne 3D (cornes) : largeur w0 -> w1 (pointe), épaisseur th."""
    bm = bmesh.new(); rings = []; n = len(pts)
    for i, p in enumerate(pts):
        p = Vector(p)
        a = Vector(pts[max(i - 1, 0)]); b = Vector(pts[min(i + 1, n - 1)])
        t = (b - a).normalized(); s = up.cross(t).normalized(); u = t.cross(s).normalized()
        f = i / (n - 1); w = w0 + (w1 - w0) * f; h = th * (1 - .7 * f)
        rings.append([bm.verts.new(p + u * w / 2), bm.verts.new(p + s * h / 2), bm.verts.new(p - u * w / 2), bm.verts.new(p - s * h / 2)])
    for A, B in zip(rings, rings[1:]):
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((A[k], A[j], B[j], B[k]))
    bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)   # grandes faces nettes, biseaux doux (rendu « Roblox » low-poly)

XF = None   # transformation appliquée aux pièces en cours (rotation de la tête)

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None):
    if XF is not None: bmesh.ops.transform(bm, matrix=XF, verts=bm.verts)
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

def _proj_pts(target, poly):
    """Projection depuis la caméra ; `target` = nom ou liste de noms (on garde la surface la plus proche)."""
    names = [target] if isinstance(target, str) else list(target); out = []
    for uv in poly:
        o, d = ray(*uv); best = None
        for nm in names:
            loc, nor, _, dist = BVH[nm].ray_cast(o, d)
            if loc is not None and (best is None or dist < best[2]): best = (loc, nor, dist)
        if best is None: print("hors cible", target, uv); continue
        out.append(best[:2])
    return out

def decal(name, target, poly, mat, parent=None, th=.012, lift=.003):
    """Décor plat (œil, marque) : polygone pixel projeté depuis la caméra sur `target`."""
    hits = _proj_pts(target, poly)
    if len(hits) < 3: print("décor ignoré", name); return
    n = sum((h[1] for h in hits), Vector()).normalized()
    par = parent or (target if isinstance(target, str) else target[0])
    make(name, hull([p + n * lift for p, _ in hits] + [p + n * th for p, _ in hits]), mat, parent=par, smooth=False)

def _lerp2(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

def line_on(name, target, pts, mat, w=.03, parent=None):
    """Rayure continue : points pixel projetés sur `target`, densifiés, décollés de 7 mm."""
    dense = []
    for a, b in zip(pts, pts[1:]):
        for t in range(4): dense.append(_lerp2(a, b, t / 4))
    dense.append(pts[-1])
    hits = [(p + nn * .007, nn) for p, nn in _proj_pts(target, dense)]
    parts = []
    for k, ((a, na), (b, nb)) in enumerate(zip(hits, hits[1:])):
        nrm = (na + nb).normalized(); t = b - a; L = t.length
        if L < 1e-4: continue
        t.normalize(); s = nrm.cross(t).normalized()
        R = Matrix((s, nrm, t)).transposed()
        f = k / max(len(hits) - 2, 1); ww = w * (1 - .75 * f)        # rayure effilée vers le bas (éclair)
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=Vector((ww, .012, L + ww * .9)), verts=bm.verts)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, R))
    make(name, merge(*parts), mat, parent=parent or target, smooth=False)

# ======================================================================= CORPS : poitrail, ventre, croupe
FD, FL = "fur_dark", "fur_light"
make("body_core", merge(
    sphere((.56, .72, .52), (0, .26, .96), seg=10, rings=7),
    sphere((.52, .55, .56), (0, -.28, 1.04), seg=10, rings=7)), FD)
make("haunch", sphere((.55, .48, .55), (0, .62, .92), seg=10, rings=7), FL, parent="body_core")
make("neck", sphere((.33, .42, .38), (0, -.58, 1.12), seg=10, rings=7), FD, parent="body_core")
make("tail", claw((0, 1.10, .78), (0, 1.42, .74), .16, n=6, bend=Vector((0, 0, 1)), bend_amt=.3), FL, parent="haunch")
# bande bordeaux le long de l'échine (collier sous les trois champignons)
SPINE = [(-.72, 1.44), (-.40, 1.55), (0.0, 1.55), (.4, 1.50), (.75, 1.42), (1.0, 1.30), (1.12, 1.16)]
SEC = [(-.30, -.07), (-.24, .05), (-.08, .09), (.08, .09), (.24, .05), (.30, -.07), (0, -.12)]   # section arrondie (x, dz)
bm_b = bmesh.new(); rings = []
for i, (y, z) in enumerate(SPINE):
    k = .55 if i in (0, len(SPINE) - 1) else 1.0
    rings.append([bm_b.verts.new((x * k, y, z + dz * k)) for x, dz in SEC])
for A, B in zip(rings, rings[1:]):
    for j in range(len(SEC)):
        jj = (j + 1) % len(SEC); bm_b.faces.new((A[j], A[jj], B[jj], B[j]))
bm_b.faces.new(rings[0]); bm_b.faces.new(list(reversed(rings[-1])))
make("back_band", bm_b, "maroon", parent="body_core")

# ======================================================================= PATTES ARRIÈRE : cuisse massive, jarret, pied rond à 3 griffes
TH = P((462, 545), .50)                  # centre de la cuisse proche, lu sur la capture
FTS = {"r": G((472, 712), .12), "l": G((268, 660), .12)}   # centres des pieds (proche, lointain)
for s, side in ((1, "r"), (-1, "l")):
    x = s * TH.x; FT = FTS[side]; fx = FT.x
    make("thigh_" + side, sphere((.32, .40, .43), (x, TH.y, TH.z), seg=10, rings=7), FD, parent="haunch")
    make("shin_" + side, ovoid((x + s * .02, TH.y - .05, TH.z - .25), (fx, FT.y + .02, .16), .24, .25), FD, parent="thigh_" + side)
    make("foot_" + side, block((.46, .54, .26), (fx, FT.y, .13), bev=.08, seg=2, taper=(.8, .78)), FD, parent="shin_" + side)
    cl = []
    for dx, L in ((-.14, .27), (0, .31), (.14, .27)):
        b = Vector((fx + dx, FT.y - .22, .115))
        cl.append(claw(b, b + Vector((dx * .4, -L, -.075)), .075, n=5, bend_amt=.0))
    make("foot_claws_" + side, merge(*cl), "cream", parent="foot_" + side)

# ======================================================================= BRAS : épaule ronde, avant-bras replié, main à 2 griffes
ARMS = {"r": dict(sh=(.50, -.42, 1.02), el=tuple(P((388, 578), .55)), wr=tuple(P((300, 590), .48))),
        "l": dict(sh=(-.48, -.50, 1.04), el=(-.52, -.62, .74), wr=tuple(P((168, 556), -.36)))}
for side, a in ARMS.items():
    sh, el, wr = Vector(a["sh"]), Vector(a["el"]), Vector(a["wr"])
    make("shoulder_" + side, sphere((.19, .22, .22), sh, seg=8, rings=6), FD, parent="body_core")
    make("upper_arm_" + side, ovoid(sh, el, .19, .19), FD, parent="shoulder_" + side)
    make("forearm_" + side, ovoid(el + (el - wr).normalized() * .06, wr, .16, .16), FD, parent="upper_arm_" + side)
    make("hand_" + side, sphere((.11, .12, .10), wr + Vector((0, -.06, -.04)), seg=8, rings=6), FD, parent="forearm_" + side)
    cl = []
    for dx in (-.05, .05):
        b = wr + Vector((dx, -.10, -.08))
        cl.append(claw(b, b + Vector((dx * .3, -.05, -.15)), .045, n=5, bend=Vector((0, -1, 0))))
    make("hand_claws_" + side, merge(*cl), "cream", parent="hand_" + side)

# ======================================================================= TÊTE : crâne facetté, mâchoire ouverte mauve, gueule lumineuse
def sym(pts):
    out = []
    for (x, y, z) in pts:
        out += [(x, y, z), (-x, y, z)]
    return out

skull = sym([(.15, -1.40, 1.32), (.16, -1.42, 1.18), (.24, -1.18, 1.44), (.33, -.95, 1.49), (.30, -.45, 1.55),
             (.30, -.50, 1.16), (.27, -1.10, 1.15), (.28, -.35, 1.20), (.35, -.85, 1.36), (.08, -1.30, 1.42), (.10, -1.44, 1.24)])
# la tête est tournée de 18° vers sa droite (gueule vers la gauche de l'image, presque de profil) autour du cou
_piv = Vector((0, -.45, 1.25))
XF = Matrix.Translation(_piv + Vector((0, .10, 0))) @ Matrix.Rotation(math.radians(-18), 4, 'Z') @ Matrix.Translation(-_piv)
make("head", hull(skull, bev=.02, seg=1), FD, parent="neck")
# arcade sourcilière : lame sombre au-dessus de l'œil
for s, side in ((1, "r"), (-1, "l")):
    make("brow_" + side, hull([(s * .30, -1.22, 1.46), (s * .39, -.95, 1.49), (s * .38, -.60, 1.52), (s * .28, -.60, 1.58),
                               (s * .26, -1.18, 1.50), (s * .32, -.95, 1.57)], bev=.01, seg=1), FD, parent="head")
jaw = sym([(.14, -1.28, 1.06), (.14, -1.26, .94), (.31, -.95, 1.09), (.29, -.95, .92), (.40, -.38, 1.13), (.37, -.38, .95)])
make("jaw", hull(jaw, bev=.02, seg=1), "gum_pink", parent="head")
make("mouth_inner", hull(sym([(.15, -1.26, 1.04), (.17, -1.26, 1.15), (.29, -.50, 1.07), (.29, -.50, 1.17)])), "mouth_glow", parent="head")
# crocs : rangée supérieure (vers le bas) et inférieure (vers le haut)
teeth_up, teeth_lo = [], []
for s in (1, -1):
    for k, y in enumerate((-1.36, -1.25, -1.13, -1.0)):
        b = Vector((s * (.15 + .035 * k), y, 1.17)); teeth_up.append(claw(b, b + Vector((0, -.02, -.11 + .015 * k)), .035, n=4, bend_amt=0))
    for k, y in enumerate((-1.30, -1.18, -1.06, -.94, -.82)):
        b = Vector((s * (.15 + .035 * k), y + .02, 1.03 + .01 * k)); teeth_lo.append(claw(b, b + Vector((0, .01, .10 - .01 * k)), .033, n=4, bend_amt=0))
make("fangs_upper", merge(*teeth_up), "cream", parent="head")
make("fangs_lower", merge(*teeth_lo), "cream", parent="jaw")
# cornes jaunes : pointe avant, lame haute recourbée, lame basse le long de l'arcade
for s, side in ((1, "r"), (-1, "l")):
    hs = [claw((s * .24, -1.20, 1.48), (s * .25, -1.22, 1.58), .04, n=4, bend=Vector((0, 1, 0)), bend_amt=.2),
          blade([(s * .25, -1.16, 1.50), (s * .28, -1.02, 1.59), (s * .31, -.88, 1.68), (s * .32, -.78, 1.73), (s * .33, -.69, 1.71)], .15, .035, .09),
          blade([(s * .30, -1.12, 1.50), (s * .35, -.92, 1.53), (s * .39, -.72, 1.56)], .13, .025, .08)]
    make("brow_horn_" + side, merge(*hs), "stripe_yellow", parent="head")
XF = None

# ======================================================================= CHAMPIGNONS : chapeaux ondulés à bord jaune, jupes à lamelles
def cap_mesh(c, R, tilt_to, tilt, lobes=7, wave=.075, phase=0.0, th=.065):
    """Chapeau : disque ondulé (bord festonné), légère cuvette, lèvre jaune relevée. Retourne (bm, mat_fn)."""
    bm = bmesh.new(); n = lobes * 6
    fr = (0.0, .45, .76, .86, 1.0)       # anneaux radiaux du dessus
    lift = (-.03, -.012, .0, .035, .03)  # cuvette + lèvre relevée
    top = []
    for i, f in enumerate(fr):
        if f == 0: top.append([bm.verts.new((0, 0, lift[i]))]); continue
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n
            rr = R * f * (1 + .045 * math.cos(lobes * a + phase) * f)
            ring.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), lift[i] + wave * f * f * math.sin(lobes * a + phase + 1.1))))
        top.append(ring)
    bot = []
    for k in range(n):
        v = top[-1][k].co
        bot.append(bm.verts.new((v.x * .97, v.y * .97, v.z - th)))
    under = bm.verts.new((0, 0, -th * 1.1))
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((top[0][0], top[1][k], top[1][j]))
        for A, B in zip(top[1:], top[2:]):
            bm.faces.new((A[k], B[k], B[j], A[j]))
        bm.faces.new((top[-1][k], bot[k], bot[j], top[-1][j]))
        bm.faces.new((bot[j], bot[k], under))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # inclinaison vers la caméra puis placement
    d = Vector(tilt_to); d.z = 0; d.normalize()
    axis = Vector((0, 0, 1)).cross(d).normalized()
    Rm = Matrix.Rotation(math.radians(tilt), 3, axis)
    place(bm, c, Rm)
    nrm = Rm @ Vector((0, 0, 1)); cc = Vector(c)
    def mat_fn(p, pc):
        r = ((pc - cc) - nrm * (pc - cc).dot(nrm)).length
        h = (pc - cc).dot(nrm)
        if h < -th * .5: return 2                     # dessous
        return 0 if r < R * .87 else 1                # dessus orange / bord jaune
    return bm, mat_fn

def skirt_mesh(top_c, bot_c, r_top, r_bot, n=22, spike=.09):
    """Jupe vert-jaune : tronc de cône évasé vers le haut, bas en dents de scie (lamelles)."""
    bm = bmesh.new(); top_c, bot_c = Vector(top_c), Vector(bot_c)
    mid_c = top_c.lerp(bot_c, .55)
    pl = lambda k: 1 + .10 * (k % 2)          # plis : lamelles verticales facettées
    T = [bm.verts.new(top_c + Vector((r_top * pl(k) * math.cos(2 * math.pi * k / n), r_top * pl(k) * math.sin(2 * math.pi * k / n), 0))) for k in range(n)]
    Mi = [bm.verts.new(mid_c + Vector((r_bot * .80 * pl(k) * math.cos(2 * math.pi * k / n), r_bot * .80 * pl(k) * math.sin(2 * math.pi * k / n), 0))) for k in range(n)]
    B = [bm.verts.new(bot_c + Vector((r_bot * pl(k) * math.cos(2 * math.pi * k / n), r_bot * pl(k) * math.sin(2 * math.pi * k / n), -spike * (k % 2)))) for k in range(n)]
    for k in range(n):
        j = (k + 1) % n
        bm.faces.new((T[k], T[j], Mi[j], Mi[k])); bm.faces.new((Mi[k], Mi[j], B[j], B[k]))
    bm.faces.new(T)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

TOWARD_CAM = (CAP["loc"].x, CAP["loc"].y, 0)
CAPS = [  # nom, centre du chapeau, rayon, inclinaison vers la caméra (°), phase des festons, centre bas de jupe
    ("cap_front", (-.12, -.20, 2.03), .74, 11, 0.3, (-.05, -.22, 1.50)),
    ("cap_mid", (.14, .40, 1.95), .70, 11, 1.6, (.05, .40, 1.46)),
    ("cap_back", (.10, .86, 1.73), .66, 11, 2.7, (.04, .86, 1.28)),
]
for name, c, R, tilt, ph, sk in CAPS:
    bm, fn = cap_mesh(c, R, TOWARD_CAM, tilt, phase=ph)
    make(name, bm, ("cap_orange", "cap_rim", "cap_rim"), parent="back_band", mat_fn=fn)
    zt = c[2] - .13; zb = sk[2]
    make(name + "_skirt", skirt_mesh((c[0], c[1], zt), sk, R * .66, R * .36), ("stem_green", "stem_dark"), parent=name,
         mat_fn=lambda p, pc, zt=zt, zb=zb: 1 if pc.z > zb + (zt - zb) * .62 else 0)

# ======================================================================= DÉCORS : œil, rayures du flanc, étincelle
decal("eye_socket_r", ("head", "brow_r"), [(132, 453), (150, 441), (200, 437), (192, 462), (160, 466)], "eye_black", th=.010)
decal("eye_r", ("head", "brow_r", "eye_socket_r"), [(142, 452), (156, 445), (192, 442), (184, 457), (160, 457)], "eye_yellow", th=.008)
decal("pupil_r", ("head", "brow_r", "eye_r"), [(164, 446), (170, 446), (167, 456), (163, 456)], "eye_black", th=.006)
make("flank_panel", hull([P(uv, .58) for uv in ((372, 424), (452, 428), (456, 500), (432, 548), (386, 550), (372, 480))] +
                         [P(uv, .36) for uv in ((372, 424), (452, 428), (456, 500), (432, 548), (386, 550), (372, 480))], bev=.03, seg=1),
     FD, parent="body_core")
line_on("flank_stripe_1", "flank_panel", [(381, 429), (396, 445), (389, 470), (398, 500)], "stripe_yellow", w=.05)
line_on("flank_stripe_2", "flank_panel", [(418, 430), (429, 460), (421, 490), (430, 515), (405, 540)], "stripe_yellow", w=.05)
line_on("flank_stripe_3", "flank_panel", [(442, 452), (447, 470), (444, 488)], "stripe_yellow", w=.035)
make("rump_sparkle", sphere(.035, (.38, .92, .80), seg=8, rings=6), "sparkle", parent="haunch", smooth=False)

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

# ======================================================================= scène de rendu
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)], "lo:", [round(x, 2) for x in lo], "hi:", [round(x, 2) for x in hi])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 40
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.82, 0.90, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = hex_lin("#8CC2DC")
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=600); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 130
chk.inputs["Color1"].default_value = hex_lin("#6A718C"); chk.inputs["Color2"].default_value = hex_lin("#737A95")
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 4.5; sun.color = (1.0, .97, .93); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun)
so.rotation_euler = Vector((.35, -.55, .9)).normalized().to_track_quat('Z', 'Y').to_euler()   # lumière d'en haut, côté caméra
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "dino_champignon.blend"))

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
