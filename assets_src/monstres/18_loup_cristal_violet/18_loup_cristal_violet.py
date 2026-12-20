# Loup cristal violet (monstre 18) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 18_loup_cristal_violet.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_18_loup_cristal_violet")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec)
def hex_rgba(h):
    h = {"#17131F": "#0C0620", "#3A3450": "#43395F", "#8B3FE0": "#8A30C8", "#E9E6F2": "#C9B1B4"}.get(h, h)   # fourrure éclaircie : la capture est nettement moins noire que le spec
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
for _id, _hx in (("viol_dk", "#240848"), ("viol_mid", "#7424C0"), ("viol_lt", "#8A30D4"), ("blade_mid", "#3FB0CC"), ("blade_lo", "#4A4668"), ("skull", "#1C1738"), ("plate", "#6C7096"), ("ridge", "#8E86C0"), ("rose_glow", "#E0508A")):
    m = bpy.data.materials.new("mat_" + _id); b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = hex_rgba(_hx); b.inputs["Roughness"].default_value = .45; M[_id] = m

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
CAP = dict(res=(640, 950), fov=40, dist=5.9, height=1.6, pitch=5.0, yaw=90.0, shift=(-0.055, 0.012))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
CAP["target"] = Vector((0, 0, 1.0))

# ======================================================================= repère pixels -> monde (profil de la capture)
S = 0.0045
def P(px, py, x=0.0):
    return Vector((x, (px - 380) * S, (703 - py) * S))

def shard(base, tip, w=.06, th=.04, mid=.4, bev=0.0, bulge=1.0, simple=True):
    """Éclat de cristal : losange effilé de base (w x th) à la pointe, vraie épaisseur."""
    base, tip = Vector(base), Vector(tip); u = tip - base; L = u.length; un = u / L
    X = Vector((1, 0, 0))
    a = X.cross(un)
    if a.length < .1: a = Vector((0, 1, 0)).cross(un)
    a.normalize(); b = un.cross(a).normalized()
    m = base + u * mid
    if simple:
        return hull([base, m + a * w, m - a * w, m + b * th, m - b * th, tip], bev=bev, seg=1)
    pts = [base + a * w * .8, base - a * w * .8, base + b * th * .8, base - b * th * .8,
           m + a * w * bulge, m - a * w * bulge, m + b * th * bulge, m - b * th * bulge, tip]
    return hull(pts, bev=bev, seg=1)

def tuft(base, tip, w, th, seg=5, rings=3):
    """Touffe de cristal gonflée : ovoïde bas-poly étiré de base à pointe, pôle tiré en pointe."""
    base, tip = Vector(base), Vector(tip); u = tip - base; L = u.length
    X = Vector((1, 0, 0)); a = X.cross(u).normalized(); b = u.cross(a).normalized()
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    for v in bm.verts:
        p = v.co.copy(); z = p.z
        k = 1.0 + (.35 if z > .5 else 0)     # pointe allongée
        v.co = Vector((p.x * w, p.y * th, z * (L / 2) * k))
    R = Matrix((a, b, u.normalized())).transposed()
    return place(bm, (base + tip) / 2 + u.normalized() * 0, R)

def shard_pair(base, tip, w, th, xs, spread=.25, **kw):
    """Même éclat posé à plusieurs x (écartés vers l'extérieur) : crinière en volume."""
    out = []
    for x in xs:
        s = 1 if x >= 0 else -1
        out.append(shard(Vector((x, base.y, base.z)), Vector((x * (1 + spread) + s * .03, tip.y, tip.z)), w, th, **kw))
    return out

def ell(c, r, seg=14, rings=9, R=None):
    bm = sphere(r, (0, 0, 0), seg=seg, rings=rings)
    return place(bm, c, R)

SH = "fur_dark"
def tri_mat(center, c, r1, r2):
    d = (c - center).length
    return 0 if d < r1 else (1 if d < r2 else 2)

# ======================================================================= CORPS : torse dressé, diagonale gueule -> poitrail -> bassin
_T = [(226,425,.16),(216,470,.19),(228,530,.24),(250,578,.22),(300,588,.27),(360,590,.27),(300,408,.24),(345,436,.29),(405,468,.30),(445,520,.28),(440,585,.26),(330,520,.34),(280,470,.33),(255,545,.31)]
torso_bm = merge(hull([P(a,b,c*s_) for a,b,c in _T for s_ in (1,-1)], bev=.04, seg=2),
                 ovoid(P(296, 448, 0), P(258, 392, 0), .25, .25, seg=8, rings=6))
make("torso", torso_bm, SH)
make("rump", ell(P(445, 545, 0), (.30, .20, .27), seg=8, rings=6), SH, parent="torso")
make("tail_base", ovoid(P(445, 505, 0), P(505, 415, 0), .17, .12, seg=8, rings=6), SH, parent="rump")

for s_ in (1, -1):
    make("thigh_" + ("r" if s_ > 0 else "l"), merge(ovoid(P(430, 505, s_ * .27), P(462, 590, s_ * .27), .18, .15, seg=9, rings=6)), "fur_dark", parent="torso")
# plastron crème facetté (pointe vers la gueule, bas en dents)
bib_pts = [P(214, 408, 0), P(240, 402, .3), P(240, 402, -.3), P(222, 430, .35), P(222, 430, -.35), P(214, 455, 0),
           P(262, 400, .24), P(262, 400, -.24), P(288, 440, .34), P(288, 440, -.34), P(290, 470, .3), P(290, 470, -.3),
           P(236, 470, .36), P(236, 470, -.36), P(250, 486, 0), P(278, 482, 0), P(262, 482, .2), P(262, 482, -.2)]
bib = hull(bib_pts, bev=.008, seg=1)
teeth = []
for x0 in (232, 256, 280):
    teeth.append(hull([P(x0 - 13, 470, .31), P(x0 + 13, 470, .31), P(x0 - 13, 470, -.31), P(x0 + 13, 470, -.31), P(x0, 514, .2), P(x0, 514, -.2)]))
make("bib", merge(bib, *teeth), "bone", parent="torso")

# ======================================================================= TÊTE (crâne facetté, arcade claire, gueule hérissée)
skull = hull([P(176, 342, -.05), P(176, 342, .05), P(180, 364, -.07), P(180, 364, .07), P(205, 326, -.09), P(205, 326, .09),
              P(205, 368, -.1), P(205, 368, .1), P(240, 318, -.15), P(240, 318, .15), P(238, 374, -.15), P(238, 374, .15),
              P(262, 304, -.23), P(262, 304, .23), P(262, 380, -.2), P(262, 380, .2), P(335, 314, -.26), P(335, 314, .26),
              P(335, 386, -.21), P(335, 386, .21), P(300, 296, 0)], bev=.01, seg=1)
make("head", skull, "skull", parent="torso")
make("head_ridge", hull([P(200, 326, -.1), P(200, 326, .1), P(240, 312, -.17), P(240, 312, .17), P(262, 298, -.24), P(262, 298, .24),
                         P(335, 306, -.27), P(335, 306, .27), P(262, 292, 0), P(335, 298, 0), P(200, 320, 0), P(335, 318, -.2), P(335, 318, .2)], bev=.006, seg=1), "plate", parent="head")
make("snout_top", hull([P(176, 338, -.05), P(176, 338, .05), P(205, 322, -.08), P(205, 322, .08), P(240, 322, -.12), P(240, 322, .12), P(232, 312, 0), P(180, 332, 0)]), "fur_leg", parent="head")
make("jaw_low", hull([P(186, 404, -.09), P(186, 404, .09), P(190, 422, -.08), P(190, 422, .08), P(250, 410, -.17), P(250, 410, .17),
                      P(250, 434, -.15), P(250, 434, .15), P(310, 388, -.19), P(310, 388, .19), P(306, 414, -.17), P(306, 414, .17)], bev=.01, seg=1), "bone", parent="head")
make("mouth", hull([P(184, 386, -.1), P(184, 386, .1), P(184, 404, -.09), P(184, 404, .09), P(308, 380, -.18), P(308, 380, .18), P(308, 396, -.16), P(308, 396, .16)]), "mouth_red", parent="head")
make("mouth_glow", hull([P(196, 388, -.07), P(196, 388, .07), P(196, 402, -.06), P(196, 402, .06), P(290, 386, -.13), P(290, 386, .13), P(290, 398, -.12), P(290, 398, .12)]), "rose_glow", parent="head")
fa = []
for k in range(9):
    x0 = 190 + k * 13
    for sx in (-.08, .08, .0):
        fa.append(hull([P(x0 - 4, 377, sx), P(x0 + 4, 377, sx), P(x0 - 4, 377, sx * 1.4), P(x0, 402, sx * 1.1)]))
        fa.append(hull([P(x0 - 4, 408, sx * 1.1), P(x0 + 4, 408, sx * 1.1), P(x0, 384, sx), P(x0 + 1, 408, sx * 1.4)]))
make("fangs", merge(*fa), "fang_cream", parent="head")
for s_, nm in ((1, "eye_r"), (-1, "eye_l")):
    make(nm, ell(P(284, 343, s_ * .235), (.05, .045, .045), seg=6, rings=4), "eye_pink", parent="head")
    make("spike_" + nm, hull([P(288, 331, s_ * .30), P(288, 359, s_ * .30), P(298, 345, s_ * .36), P(298, 345, s_ * .22), P(366, 308, s_ * .56), P(318, 330, s_ * .38)]), "eye_pink", parent="head")
for s_, nm in ((1, "ear_r"), (-1, "ear_l")):
    make(nm, shard(P(222, 322, s_ * .15), P(212, 296, s_ * .19), .045, .03, mid=.3), "fur_leg", parent="head")

# ======================================================================= CRINIÈRE : masse dense de touffes, sombre à la base, claire aux pointes
MC = P(330, 400, 0)
mane_defs = [((262, 300), (250, 255)), ((285, 296), (292, 250)), ((310, 300), (324, 262)), ((335, 312), (360, 278)),
    ((335, 320), (413, 330)), ((328, 345), (398, 365)), ((323, 362), (386, 380)), ((320, 385), (366, 395)),
    ((310, 405), (340, 440)), ((330, 330), (385, 305)), ((300, 325), (330, 262)),
    ((315, 410), (380, 405)), ((345, 425), (415, 410)), ((350, 440), (405, 440)),
    ((340, 330), (418, 336)), ((335, 362), (408, 376)), ((338, 395), (398, 412)), ((345, 300), (410, 300)), ((330, 300), (395, 318)),
    ((318, 340), (392, 350)), ((322, 372), (385, 392)), ((325, 395), (372, 418)), ((300, 300), (350, 270)), ((320, 320), (400, 345)),
    ((315, 430), (360, 470)), ((330, 445), (388, 478)), ((335, 410), (395, 438)), ((345, 455), (412, 470))]
mane = []
for _i, (b, t) in enumerate(mane_defs):
    for x, wx in ((.0, 1.0), (.26, 1.0), (-.26, 1.0)):
        mane.append(tuft(P(b[0], b[1], x), P(t[0], t[1], x * 1.2), (.10 if _i < 4 else .15) * wx, .09, seg=5, rings=3))
make("mane", merge(*mane), ("viol_dk", "viol_mid", "viol_lt"), parent="head", mat_fn=lambda p, c: (0 if c.z > 2.0 else 1) if c.z > 1.9 else tri_mat(MC, c, .42, .66))

# dos et flanc jusqu'à la hanche
FC = P(340, 470, 0)
back_defs = [((345, 428), (420, 400)), ((365, 425), (440, 410)), ((390, 420), (470, 405)), ((405, 430), (472, 425)),
             ((345, 440), (400, 470)), ((390, 455), (455, 470)), ((410, 480), (468, 490)),
             ((355, 470), (448, 480)), ((372, 495), (462, 500)), ((380, 520), (456, 530)), ((352, 515), (385, 575)),
             ((372, 528), (368, 580)), ((395, 532), (392, 580)),
             ((340, 495), (325, 548)), ((330, 520), (350, 570)), ((405, 455), (440, 440)),]
bk = []
for (b, t) in back_defs:
    for x, wx in ((.0, .8), (.3, 1.0), (-.3, 1.0)):
        if x == 0 and b[1] > 440: continue
        bk.append(tuft(P(b[0], b[1], x), P(t[0], t[1], x * 1.1), .1 * wx, .09))
make("back_mane", merge(*bk), ("viol_dk", "viol_mid", "viol_lt"), parent="torso", mat_fn=lambda p, c: tri_mat(FC, c, .30, .48))

# arête dorsale claire (plaques lilas) avec reflet cyan, comme sur la capture
make("back_ridge", merge(hull([P(312, 425, .16), P(312, 425, -.16), P(330, 410, .2), P(330, 410, -.2), P(400, 396, .2), P(400, 396, -.2), P(446, 402, .14), P(446, 402, -.14),
                              P(432, 424, .18), P(432, 424, -.18), P(380, 436, .2), P(380, 436, -.2), P(336, 440, .16), P(336, 440, -.16)], bev=.006, seg=1),
                         hull([P(352, 440, .17), P(352, 440, -.17), P(398, 436, .17), P(398, 436, -.17), P(392, 450, .12), P(392, 450, -.12), P(360, 452, .1), P(360, 452, -.1)], bev=.004, seg=1)),
     ("ridge", "crystal_cyan"), parent="torso", mat_fn=lambda p, c: 1 if c.z < P(0, 436).z + .0 and c.y > P(352, 0).y and c.y < P(400, 0).y else 0)
# cristaux dorsaux clairs à pointe cyan
cr = []
for (b, t) in (((350, 425), (425, 392)), ((372, 420), (448, 400)), ((395, 418), (470, 396))):
    for x in (.0, .16, -.16):
        bb = P(b[0], b[1], x); tt = P(t[0], t[1], x * 1.1)
        cr.append(shard(bb, bb + (tt - bb) * .6, .06, .04, mid=.5))
make("back_crystals", merge(*cr), "viol_lt", parent="torso")
cr2 = []
for (b, t) in (((350, 425), (425, 392)), ((372, 420), (448, 400)), ((395, 418), (470, 396))):
    for x in (.0, .16, -.16):
        bb = P(b[0], b[1], x); tt = P(t[0], t[1], x * 1.1)
        cr2.append(shard(bb + (tt - bb) * .55, tt, .05, .035, mid=.3))
make("back_crystals_tip", merge(*cr2), "crystal_cyan", parent="back_crystals")

# ======================================================================= ÉVENTAIL DE QUEUE : lames longues, dégradé violet -> cyan
def blade(base, tip, w, th, t0, t1):
    u = tip - base; X = Vector((1, 0, 0)); a = X.cross(u).normalized(); b = u.cross(a).normalized()
    def prof(t):
        return w * (t / .3 if t < .3 else max(0.02, (1 - t) / .7))
    pts = []
    for t in (t0, t1):
        c = base + u * t; ww = prof(t); tt = th * (ww / w)
        pts += [c + a * ww, c - a * ww, c + b * tt, c - b * tt]
    return hull(pts, bev=0, seg=1)
b_lo, b_mid, b_hi = [], [], []
tail_defs = [((497, 392), (572, 368), .09), ((502, 417), (592, 420), .095), ((505, 440), (584, 470), .09), ((503, 452), (556, 492), .075), ((495, 380), (520, 345), .05)]
for (b, t, w) in tail_defs:
    for x in (.0, .13, -.13):
        bb = P(b[0], b[1], x * .6); tt = P(t[0], t[1], x * 1.8)
        b_lo.append(blade(bb, tt, w * 1.15, .028, 0, .40)); b_mid.append(blade(bb, tt, w * 1.15, .028, .40, .66)); b_hi.append(blade(bb, tt, w * 1.15, .028, .66, 1.0))
make("tail_blades_lo", merge(*b_lo), "blade_lo", parent="tail_base")
make("tail_blades_mid", merge(*b_mid), "blade_mid", parent="tail_base")
make("tail_blades_cyan", merge(*b_hi), "crystal_cyan", parent="tail_base")
tw = []
for x in (.0, .1, -.1):
    tw.append(shard(P(472, 395, x * .5), P(540, 348, x * 1.5), .055, .03, mid=.4))
make("tail_white", merge(*tw), "crystal_white", parent="tail_base")
tp = []
for (b, t) in (((430, 418), (482, 405)), ((440, 432), (480, 428)), ((425, 405), (470, 388))):
    for x in (.0, .1, -.1):
        tp.append(tuft(P(b[0], b[1], x * .5), P(t[0], t[1], x * 1.4), .07, .06))
make("tail_purple", merge(*tp), "viol_mid", parent="tail_base")

# ======================================================================= BRAS
def claws(c, dirv, n, spread, w=.045, L=.17):
    out = []
    for i in range(n):
        o = (i - (n - 1) / 2) * spread
        base = c + Vector((0, o, 0)); tip = base + dirv * L
        out.append(shard(base, tip, w, .04, mid=.3))
    return out

def limb(name, pts, radii, mat, parent, ww=None):
    parts = []
    for (a, b), r in zip(zip(pts, pts[1:]), radii):
        parts.append(segment(a, b, r * 1.15, r * 1.4, taper=(.85, .85), bev=.03, seg=1, ext=(r * .5, r * .4), up=Vector((1, 0, 0))))
    return make(name, merge(*parts), mat, parent=parent)

sh_n, el_n, wr_n = P(398, 505, .33), P(350, 520, .36), P(305, 538, .33)
limb("arm_r", [sh_n, el_n, wr_n], (.115, .095, .075), "fur_leg", "torso")
make("hand_r", ell(wr_n + Vector((0, -.03, -.03)), (.08, .10, .07), seg=8, rings=5), "fur_leg", parent="arm_r")
make("claws_hand_r", merge(*claws(wr_n + Vector((0, -.04, -.07)), Vector((0, -.25, -.95)).normalized(), 3, .075)), "claw_white", parent="hand_r")
sh_f, el_f, wr_f = P(262, 495, -.32), P(235, 505, -.38), P(205, 512, -.38)
limb("arm_l", [sh_f, el_f, wr_f], (.09, .075, .06), "fur_dark", "torso")
make("hand_l", ell(wr_f + Vector((0, -.02, -.03)), (.08, .09, .06), seg=8, rings=5), "fur_dark", parent="arm_l")
make("claws_hand_l", merge(*claws(wr_f + Vector((0, -.04, -.06)), Vector((0, -.25, -.95)).normalized(), 3, .075)), "claw_white", parent="hand_l")

# ======================================================================= JAMBES : bottes larges facettées, genou arrière fléchi
def leg(side, sfx, hip, knee, ankle, toe, rads, mat="fur_leg"):
    limb("leg_" + sfx, [hip, knee, ankle], rads, mat, "torso")
    make("boot_" + sfx, block((.15, .13, .16), (ankle.x, ankle.y, ankle.z - .02), bev=.03, seg=1, taper=(.8, .85)), mat, parent="leg_" + sfx)
    make("paw_" + sfx, ell(Vector((toe.x, toe.y, .08)), (.085, .14, .06), seg=8, rings=5), "fur_leg", parent="leg_" + sfx)
    cl = []
    for i, o in enumerate((-.11, -.01, .09)):
        base = Vector((toe.x, toe.y - .05 + o, .13)); tip = Vector((toe.x, toe.y - .05 + o - .08, .01))
        cl.append(shard(base, tip, .045, .04, mid=.3))
    make("claws_" + sfx, merge(*cl), "claw_white", parent="paw_" + sfx)

for s_, k in ((1, "r"), (-1, "l")):
    leg(s_, "front_" + k, P(318, 580, s_ * .28), P(298, 630, s_ * .27), P(278, 668, s_ * .26), P(255, 678, s_ * .26), (.105, .09, .075))
    leg(s_, "hind_" + k, P(464, 565, s_ * .30), P(468, 630, s_ * .29), P(455, 682, s_ * .27), P(431, 697, s_ * .27), (.125, .1, .075))

# ======================================================================= tête tournée vers la caméra (comme sur la capture)
HEAD_YAW = 26; HEAD_PITCH = 9; HEAD_ROLL = 12
bpy.context.view_layer.update()
pv = P(300, 400, 0)
Rz = Matrix.Translation(pv) @ Matrix.Rotation(math.radians(HEAD_YAW), 4, 'Z') @ Matrix.Rotation(math.radians(HEAD_PITCH), 4, 'X') @ Matrix.Rotation(math.radians(HEAD_ROLL), 4, 'Y') @ Matrix.Scale(1.03, 4) @ Matrix.Translation(-pv)
for n in ("head", "head_ridge", "snout_top", "mouth_glow", "jaw_low", "mouth", "fangs", "eye_r", "eye_l", "spike_eye_r", "spike_eye_l", "ear_r", "ear_l", ):
    OBJ[n][0].matrix_world = Rz @ OBJ[n][0].matrix_world
# ======================================================================= parentage (matrices à jour d'abord)
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
print({o.name: sum(len(p.vertices)-2 for p in o.data.polygons) for o in meshes}); print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "loup_cristal_violet.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = int(os.environ.get('SAMP','48'))
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.86, 0.80, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.6
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.30, 0.55, 0.78, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=400); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 30
chk.inputs["Color1"].default_value = (.075, .085, .13, 1); chk.inputs["Color2"].default_value = (.09, .10, .15, 1)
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
    co.location = CAP["loc"]; co.rotation_euler = (CAP["target"] - CAP["loc"]).to_track_quat('-Z', 'Y').to_euler()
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
