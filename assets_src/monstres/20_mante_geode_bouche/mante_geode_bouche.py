# Mante turquoise à pot de gemmes (monstre 20) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python mante_geode_bouche.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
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
coll = bpy.data.collections.new("monster_20_mante_geode_bouche")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec + teintes lues sur la capture)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

PAL = [dict(c) for c in spec["palette"]]
for c in PAL:
    if c["id"] == "teal_light": c["hex"] = "#58D3B4"   # la capture est plus verte que la palette
    if c["id"] == "lid_blue": pass
PAL += [dict(id="lid_blue", hex="#46687E", finish="matte"),      # couvercle du pot (plus clair que navy_pot sur la capture)
        dict(id="rim_blue", hex="#86B3C4", finish="matte"),      # rebord pâle du pot
        dict(id="pot_inner", hex="#8A2160", finish="matte"),     # intérieur magenta sombre du pot
        dict(id="beige_shade", hex="#B3A294", finish="matte"),   # bavette dans l'ombre
        dict(id="tooth_peach", hex="#EDBB9E", finish="matte"),  # dents/mâchoire plus orangées sur la capture
        dict(id="gem_cap", hex="#EE40B6", finish="glossy"),      # gemmes plus magenta sur la capture
        dict(id="teal_deep", hex="#163F45", finish="matte"),     # face/gorge très sombres sur la capture
        dict(id="glow", hex="#FFFFFF", finish="emissive")]       # étincelle du poignet
M = {}
for c in PAL:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .22, "metal": .3, "emissive": .6}[c["finish"]]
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

# ======================================================================= caméra de la capture (horizontale, regarde +Y, point principal décalé)
# reference.jpg 640x950 : FOV vertical 40°, horizon à y=210 px -> caméra horizontale + décalage d'objectif.
RES = (640, 950); FOV = 40.0; F = (RES[1] / 2) / math.tan(math.radians(FOV / 2)); CX, CY = 320.0, 210.0
DC = 5.7; HC = 2.6
CAP = dict(res=RES, fov=FOV, loc=Vector((0, -DC, HC)), shift=(0.0, -(RES[1] / 2 - CY) / RES[1]))

def P(px, py, D=5.7):
    """Pixel de la capture -> point 3D à la distance D (le long de l'axe caméra +Y)."""
    return Vector(((px - CX) / F * D, D - DC, HC - (py - CY) / F * D))

def S(px, D=5.7):
    return px / F * D

def cap_dir_to(p):
    return (Vector(p) - CAP["loc"]).normalized()

def PH(pts, back=.3, bev=.0, seg=1, rel=None):
    """Enveloppe convexe de points (px, py, D) + copies reculées de `back` le long du rayon de vue (épaisseur 3D)."""
    L = [P(*p) for p in pts] + [P(p[0], p[1], p[2] + back) for p in pts]
    return hull(L, bev=bev, seg=seg)

def ER(px, py, D, a, b, th=0):
    """Anneau elliptique dans le plan écran : centre (px,py,D), demi-axes a,b en pixels, angle th (degrés, sens horaire écran)."""
    t = math.radians(th); c = P(px, py, D); sa, sb = S(a, D), S(b, D)
    return (c, Vector((math.cos(t) * sa, 0, -math.sin(t) * sa)), Vector((-math.sin(t) * sb, 0, -math.cos(t) * sb)))

def loft(rings, n=14, cap=True, closed=False, phase=0.0, front=True):
    bm = bmesh.new(); R = []
    for (c, U, V) in rings:
        R.append([bm.verts.new(c + U * math.cos(2 * math.pi * (i + phase) / n) + V * math.sin(2 * math.pi * (i + phase) / n)) for i in range(n)])
    pairs = list(zip(R, R[1:])) + ([(R[-1], R[0])] if closed else [])
    for A, B in pairs:
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((A[i], A[j], B[j], B[i]))
    if cap and not closed:
        bm.faces.new(R[-1])
        if front: bm.faces.new(R[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def ell(px, py, D, rx, ry, rd, seg=10, rings=6, th=0):
    """Ellipsoïde facetté basse résolution : demi-axes rx, ry en pixels, rd = demi-profondeur en m."""
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    bmesh.ops.scale(bm, vec=Vector((S(rx, D), rd, S(ry, D))), verts=bm.verts)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(-th), 3, 'Y'), verts=bm.verts)
    return place(bm, P(px, py, D))

def gem_bowl(px, py, w, D=5.2, h=.2):
    """Gemme en bipyramide, pointe vers la caméra : ceinture à 5 pans + pointe légèrement décalée."""
    r = w / 2; ph = (px * 7 + py * 3) % 72
    belt = [(px + r * math.cos(math.radians(ph + 72 * k + 18)), py + r * .92 * math.sin(math.radians(ph + 72 * k + 18)) + 2, D) for k in range(5)]
    pts = [P(*q) for q in belt] + [P(px + 2, py - r * .38, D - h), P(px - 1, py + r * .55, D + h * .8)]
    return hull(pts, bev=.004, seg=1)

def gem_hang(px, py, w, hu, hd, D=5.05):
    """Gemme suspendue sous le couvercle : anneau haut, ceinture, pointe basse (silhouette de cristal pendant)."""
    r = w / 2; pts = []
    for k in range(6):
        t = math.radians(60 * k + 30); dD = S(r, D) * .9 * math.sin(t)
        pts.append(P(px + r * math.cos(t), py, D + dD)); pts.append(P(px + .8 * r * math.cos(t), py - hu, D + dD * .8))
    pts.append(P(px + 1, py + hd, D))
    return hull(pts, bev=.004, seg=1)
# ======================================================================= décor 2D -> 3D : helpers de projection pour les décors plats
def decal(name, target, poly_px, mat, parent=None, th=.012):
    """Décor plat (œil) : polygone en pixels de la capture, projeté depuis la caméra sur `target`, extrudé selon la normale."""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (x, y) in poly_px:
        d = (P(x, y, 5.7) - CAP["loc"]).normalized()
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], d)
        if loc is None: print("décor hors cible", name, (x, y)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .004 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

TD, TL, TDK = "teal_dark", "teal_light", "dark_gap"

# ======================================================================= TRONC : ellipsoïdes facettés
make("torso", ell(322, 560, 6.0, 42, 52, .28, seg=8, rings=5), TDK)
make("head_dark", ell(335, 452, 5.98, 92, 80, .34, seg=10, rings=6), "teal_deep", parent="torso")
make("face_plate", PH([(246, 392, 5.8), (336, 384, 5.62), (420, 386, 5.8), (425, 480, 5.85), (336, 470, 5.62), (250, 470, 5.8)], back=.3, bev=.01), "teal_deep", parent="head_dark")
make("mouth_cavity", ell(322, 452, 5.7, 70, 34, .12, seg=8, rings=4), TDK, parent="head_dark")
# plastron bas : deux facettes turquoise + base sombre
make("chest_low", PH([(262, 546, 5.85), (278, 512, 5.8), (305, 508, 5.8), (346, 560, 5.8), (348, 602, 5.85), (310, 607, 5.8), (283, 606, 5.85)], back=.35, bev=.006), TL, parent="torso")
make("chest_facet", PH([(304, 570, 5.6), (338, 568, 5.6), (342, 625, 5.7), (310, 612, 5.65)], back=.3, bev=.006), TL, parent="chest_low")
make("belly_dark", PH([(292, 604, 5.85), (342, 610, 5.85), (346, 645, 5.9), (326, 654, 5.9), (300, 632, 5.9)], back=.3), TDK, parent="torso")

# ======================================================================= ABDOMEN rouge : tronc + lobe droit + lame gauche
make("abdomen_trunk", PH([(343, 546, 5.85), (386, 548, 5.85), (398, 598, 5.8), (402, 630, 5.8), (340, 634, 5.75), (334, 600, 5.8)], back=.3, bev=.008), "coral", parent="torso")
make("abdomen_lobe", PH([(347, 597, 5.7), (383, 597, 5.7), (397, 630, 5.7), (401, 684, 5.75), (372, 704, 5.8), (335, 628, 5.7)], back=.3, bev=.01), "coral", parent="abdomen_trunk")
make("abdomen_blade", PH([(337, 628, 5.6), (362, 645, 5.6), (377, 719, 5.7), (361, 717, 5.7), (343, 676, 5.65)], back=.22, bev=.006), "coral", parent="abdomen_trunk")

# ======================================================================= TÊTE : casque turquoise clair en V, crête à cristaux, mâchoire à crocs
HELM = [(217, 377, 5.85), (219, 334, 5.88), (262, 338, 5.7), (300, 330, 5.75), (372, 326, 5.75), (432, 322, 5.8), (447, 340, 5.85), (446, 372, 5.85),
        (430, 373, 5.7), (368, 392, 5.55), (300, 425, 5.45), (287, 418, 5.5), (258, 390, 5.6), (247, 387, 5.7), (222, 375, 5.8), (300, 356, 5.45), (258, 352, 5.6), (350, 346, 5.6)]
make("helm", PH(HELM, back=.5, bev=.006), TL, parent="head_dark")
make("crest_spike", PH([(283, 300, 5.75), (330, 297, 5.75), (357, 262, 5.8), (381, 312, 5.7), (372, 346, 5.62), (300, 346, 5.62)], back=.35, bev=.004), TL, parent="helm")
make("crest_right", PH([(366, 312, 5.7), (404, 289, 5.7), (434, 290, 5.7), (450, 318, 5.75), (428, 340, 5.7), (384, 336, 5.65)], back=.14, bev=.003), TL, parent="helm")
make("crest_left", PH([(216, 335, 5.8), (240, 318, 5.75), (262, 326, 5.7), (232, 352, 5.7), (212, 380, 5.85)], back=.3, bev=.004), TL, parent="helm")
make("jaw_back", PH([(240, 422, 5.55), (402, 418, 5.55), (402, 470, 5.58), (340, 490, 5.58), (290, 480, 5.58), (245, 472, 5.58)], back=.22, bev=.006), "tooth_peach", parent="head_dark")
FANGS = [((237, 267), 418, (246, 492)), ((262, 292), 426, (270, 514)), ((283, 309), 430, (297, 484)),
         ((311, 337), 428, (324, 477)), ((339, 368), 416, (353, 508)), ((368, 399), 418, (386, 490))]
for i, ((x0, x1), yt, (tx, ty)) in enumerate(FANGS):
    cx = (x0 + x1) / 2; hw = (x1 - x0) / 2; ym = yt + (ty - yt) * .42
    pts = [P(x0, yt, 5.42), P(x1, yt, 5.42), P(x0 + 3, yt, 5.62), P(x1 - 3, yt, 5.62), P(tx, ty, 5.48),
           P(cx - hw, ym, 5.45), P(cx + hw, ym, 5.45), P(cx - hw * .7, ym, 5.6), P(cx + hw * .7, ym, 5.6), P(cx, ym, 5.36)]
    make("fang_%d" % (i + 1), hull(pts, bev=.003, seg=1), "tooth_peach", parent="jaw_back", smooth=False)
make("bib", PH([(283, 470, 5.52), (395, 468, 5.55), (398, 506, 5.58), (392, 530, 5.62), (352, 569, 5.66), (322, 533, 5.62), (300, 492, 5.55)], back=.3, bev=.006), "beige_shade", parent="head_dark")
make("bib_ledge_a", PH([(340, 490, 5.47), (396, 498, 5.5), (398, 520, 5.52), (344, 514, 5.48)], back=.12, bev=.005), "beige_shade", parent="bib")
make("bib_ledge_b", PH([(322, 520, 5.48), (392, 524, 5.52), (360, 560, 5.56), (332, 540, 5.52)], back=.12, bev=.005), "beige", parent="bib")
decal("eye_left", "face_plate", [(260, 392), (269, 393), (286, 414), (281, 424), (268, 424), (262, 403)], "yellow_eye", parent="face_plate", th=.03)
decal("eye_right", "face_plate", [(368, 390), (358, 399), (333, 417), (343, 426), (354, 423), (365, 404)], "yellow_eye", parent="face_plate", th=.03)

# ======================================================================= ANTENNES rouges arquées (tubes à section facettée, pointe effilée)
def antenna(name, pts, w0, w1, parent):
    parts = []; n = len(pts) - 1
    for k, (a, b) in enumerate(zip(pts, pts[1:])):
        wa = w0 + (w1 - w0) * k / n; wb = w0 + (w1 - w0) * (k + 1) / n
        if k == n - 1: wb = 3
        A, B = P(*a), P(*b)
        parts.append(segment(A, B, S(wa, a[2]), S(wa, a[2]) * .8, taper=(wb / wa, wb / wa), bev=S(wa, a[2]) * .22, seg=1, ext=(S(wa, a[2]) * .5, S(wa, a[2]) * .5)))
    make(name, merge(*parts), "coral", parent=parent)
antenna("antenna_left", [(299, 360, 5.5), (291, 326, 5.55), (279, 288, 5.6), (264, 257, 5.7), (244, 233, 5.8), (215, 217, 5.9)], 15, 11, "helm")
antenna("antenna_right", [(338, 354, 5.5), (351, 316, 5.55), (377, 274, 5.6), (409, 243, 5.7), (453, 224, 5.8), (506, 213, 5.9), (562, 238, 6.0)], 18, 11, "helm")

# ======================================================================= BRAS GAUCHE + PINCE rouge
make("arm_left", segment(P(246, 446, 5.9), P(170, 446, 5.9), S(28), S(26), bev=.025, seg=1, ext=(.04, 0)), TD, parent="torso")
make("wrist_spark", sphere((S(8), S(8), S(8)), P(166, 446, 5.6), seg=8, rings=5), "glow", parent="arm_left", smooth=False)
make("wrist_dark", PH([(150, 455, 5.75), (165, 452, 5.75), (166, 468, 5.75), (152, 470, 5.75)], back=.1, bev=.004), "pot_inner", parent="arm_left")
make("claw_upper", PH([(88, 453, 5.7), (100, 428, 5.7), (132, 420, 5.7), (160, 426, 5.7), (164, 440, 5.7), (158, 452, 5.7), (132, 456, 5.7), (108, 452, 5.7)], back=.24, bev=.01), "coral", parent="arm_left")
make("claw_hook", PH([(88, 453, 5.68), (110, 450, 5.68), (113, 468, 5.68), (99, 489, 5.68), (91, 487, 5.68), (85, 468, 5.68)], back=.2, bev=.006), "coral", parent="claw_upper")
make("claw_lower", PH([(124, 462, 5.62), (158, 452, 5.62), (150, 472, 5.62), (131, 499, 5.65), (121, 498, 5.65), (118, 472, 5.62)], back=.2, bev=.008), "coral", parent="claw_upper")

# ======================================================================= BRAS DROIT (porte le pot) + POT-COQUILLE
make("arm_right", PH([(392, 452, 5.9), (444, 448, 5.7), (446, 482, 5.7), (398, 494, 5.9)], back=.3, bev=.01), TD, parent="torso")
make("arm_right_low", PH([(400, 470, 5.95), (440, 478, 5.8), (448, 540, 5.8), (408, 524, 5.95)], back=.3, bev=.01), TDK, parent="arm_right")
# cuve : loft d'anneaux elliptiques (rebord -> fond), faces avant tournées vers la caméra
POT = [ER(554, 603, 5.2, 146, 110, 54), ER(542, 620, 5.45, 138, 104, 54), ER(524, 640, 5.7, 118, 86, 54), ER(508, 656, 5.95, 60, 42, 54)]
make("pot_body", loft(POT, n=14, front=False), "navy_pot", parent="arm_right_low")
make("pot_rim", loft([ER(554, 604, 5.16, 150, 116, 52), ER(554, 604, 5.16, 128, 96, 52), ER(552, 606, 5.3, 128, 96, 52), ER(552, 606, 5.3, 150, 116, 52)], n=14, cap=False, closed=True), "rim_blue", parent="pot_body")
make("pot_floor", loft([ER(554, 606, 5.32, 128, 95, 52), ER(540, 626, 5.62, 104, 76, 52), ER(520, 650, 5.85, 50, 38, 52)], n=14), "pot_inner", parent="pot_body")
GEMS = [(457, 523, 40), (466, 560, 56), (516, 572, 48), (487, 598, 70), (538, 629, 80), (554, 596, 56), (563, 521, 52), (593, 548, 58), (606, 579, 62), (614, 620, 82), (520, 528, 40)]
for i, (gx, gy, gw) in enumerate(GEMS):
    make("gem_bowl_%d" % (i + 1), gem_bowl(gx, gy, gw), "gem_cap", parent="pot_floor", smooth=False)
# couvercle : coque facettée en dôme au-dessus de l'ouverture, débordant du cadre à droite
LID = [(424, 441, 5.25), (440, 372, 5.3), (470, 320, 5.3), (515, 281, 5.4), (640, 284, 5.4), (704, 330, 5.4), (706, 430, 5.3),
       (600, 396, 5.15), (540, 402, 5.15), (500, 447, 5.15), (470, 400, 5.1), (560, 330, 5.05), (640, 340, 5.05)]
make("pot_lid", PH(LID, back=.6, bev=.01), "lid_blue", parent="pot_body")
make("lid_lip", PH([(424, 441, 5.2), (500, 449, 5.1), (520, 436, 5.12), (470, 415, 5.1), (432, 408, 5.2)], back=.1, bev=.006), "navy_pot", parent="pot_lid")
HANG = [(450, 434, 40, 30, 14), (490, 436, 58, 30, 16), (528, 432, 70, 42, 16), (580, 418, 90, 64, 28), (632, 440, 64, 36, 16), (676, 430, 56, 34, 16)]
for i, (gx, gy, gw, hd, hu) in enumerate(HANG):
    make("gem_lid_%d" % (i + 1), gem_hang(gx, gy, gw, hu, hd), "gem_cap", parent="pot_lid", smooth=False)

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "mante_geode_bouche.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.84, 0.90, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.20, 0.50, 0.72, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=300); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 190
chk.inputs["Color1"].default_value = (.085, .105, .150, 1); chk.inputs["Color2"].default_value = (.10, .12, .175, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
ground_rot = math.radians(24)
gm.materials.append(gmat); gmat.use_nodes = True; ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground); ground.rotation_euler = (0, 0, ground_rot)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 4.2; sun.color = (1.0, .96, .92); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(20), math.radians(9), math.radians(0))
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
    co.location = CAP["loc"]; co.rotation_euler = (math.radians(90), 0, 0)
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
