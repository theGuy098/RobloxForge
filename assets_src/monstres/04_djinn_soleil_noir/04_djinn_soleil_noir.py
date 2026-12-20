# Djinn 04 (soleil noir) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 04_djinn_soleil_noir.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
#   vues : capture (même cadrage que reference.jpg), face, profil, dessus, trois_quarts
# Principe : la caméra de la capture est fixée d'abord ; chaque pièce est posée à partir de points
# mesurés en pixels sur reference.jpg, dé-projetés à une profondeur choisie (fonction U).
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
coll = bpy.data.collections.new("monster_04_djinn_soleil_noir")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
def new_mat(mid, hexcol, finish, emit=1.0):
    m = bpy.data.materials.new("mat_" + mid)
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(hexcol)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[finish]
    if finish == "metal": b.inputs["Metallic"].default_value = .45; b.inputs["Roughness"].default_value = .45
    if finish == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    M[mid] = m

for c in spec["palette"]:
    new_mat(c["id"], c["hex"], c["finish"])
# teintes vues sur la capture qui ne sont pas dans la palette du spec (écart signalé dans le rapport) :
new_mat("star_gold", "#F4EAA0", "matte")      # étoile et anneau de tête : or pâle presque crème
new_mat("cuff_red", "#8A2A0E", "matte")       # intérieur rouge-orangé des bracelets
new_mat("hand_dark", "#3A1C4E", "matte")      # paumes violet sombre
_bd = M["black_disc"].node_tree.nodes["Principled BSDF"]
_bd.inputs["Roughness"].default_value = 1.0; _bd.inputs["Specular IOR Level"].default_value = 0.0
M["gem_cyan"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.0
new_mat("palm_glow", "#D8582A", "emissive", emit=.6)     # lueur orangée dans la paume gauche
new_mat("palm_core", "#FFC845", "emissive", emit=.9)     # coeur jaune de la lueur
new_mat("cream_sash", "#D9C49C", "matte")   # écharpe : crème plus sourd que les plumes

P, PD, BLK, CR, G, GO, WG, HM, GEM = ("purple", "purple_dark", "black_disc", "cream", "gold", "gold_orange",
                                      "wing_gold", "hand_mauve", "gem_cyan")

# ======================================================================= caméra de la capture (fixée d'abord)
RES = (640, 950)
FOV = 40.0
FPX = (RES[1] / 2) / math.tan(math.radians(FOV / 2))          # focale en pixels
HORIZON = 283                                                 # ligne sol/ciel sur la capture
PITCH = math.degrees(math.atan((RES[1] / 2 - HORIZON) / FPX))
YAW = 15.0
DIST = 5.5
CAM_R = Euler((math.radians(90 - PITCH), 0, math.radians(YAW))).to_matrix()

def ray(px, py):
    return (CAM_R @ Vector(((px - RES[0] / 2) / FPX, -(py - RES[1] / 2) / FPX, -1))).normalized()

CAM_LOC = Vector((0, -0.05, 2.22)) - ray(309, 352) * DIST      # le centre du disque de tête vise (309,352)
CAP = dict(loc=CAM_LOC)
K = DIST / FPX                                                # mètres par pixel à la distance du sujet

def U(px, py, y):
    """Point monde vu au pixel (px,py) de la capture, sur le plan de profondeur Y=y."""
    d = ray(px, py); t = (y - CAM_LOC.y) / d.y
    return CAM_LOC + d * t

def cap_dir_to(p):
    return (Vector(p) - CAM_LOC).normalized()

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

def ring_on(center, axis, r_in, r_out, thick, n=20, bev=.008):
    bm = annulus_y(r_in, r_out, -thick / 2, thick / 2, 0, 0, n=n, bev=bev, seg=1)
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

def tube(pts, rad, n=8, rot=None, up=None, caps=True):
    """Tube facetté balayé le long d'une polyligne 3D ; rad[i] = (demi-largeur, demi-épaisseur).
    La demi-épaisseur est prise selon `up` (transporté le long du tube), la demi-largeur dans le plan image."""
    pts = [Vector(p) for p in pts]; bm = bmesh.new(); rings = []
    T = []
    for i in range(len(pts)):
        a = pts[max(i - 1, 0)]; b = pts[min(i + 1, len(pts) - 1)]
        T.append((b - a).normalized())
    nrm = Vector(up) if up is not None else -cap_dir_to(pts[0])
    nrm = (nrm - T[0] * nrm.dot(T[0])).normalized()
    off = math.pi / n if rot is None else rot
    for i, p in enumerate(pts):
        nrm = (nrm - T[i] * nrm.dot(T[i])).normalized()
        bi = T[i].cross(nrm)
        rw, rd = rad[i]
        rings.append([bm.verts.new(p + nrm * (rd * math.cos(2 * math.pi * k / n + off)) + bi * (rw * math.sin(2 * math.pi * k / n + off)))
                      for k in range(n)])
    for A, B in zip(rings, rings[1:]):
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((A[k], A[j], B[j], B[k]))
    if caps:
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def tube_px(spec_pts, n=8, rot=None, up=None, ratio=1.0):
    """spec_pts = [(px, py, y, r_px[, rd_px]), ...] : centres mesurés sur la capture."""
    pts = [U(s[0], s[1], s[2]) for s in spec_pts]
    rad = [(s[3] * K, (s[4] if len(s) > 4 else s[3] * ratio) * K) for s in spec_pts]
    return tube(pts, rad, n=n, rot=rot, up=up)

def slab(poly, yf, yb, bev_px=3.0, bev_d=.025, shrink_back=1.0):
    """Volume convexe dont le contour vu de la caméra suit `poly` (pixels), entre les profondeurs yf et yb.
    La face avant est rentrée de bev_px pixels (biseau)."""
    cx = sum(p[0] for p in poly) / len(poly); cy = sum(p[1] for p in poly) / len(poly)
    def shr(p, k):
        dx, dy = p[0] - cx, p[1] - cy; L = math.hypot(dx, dy) or 1
        return (p[0] - dx / L * k, p[1] - dy / L * k)
    pts = [U(*shr(p, bev_px), yf) for p in poly] + [U(*p, yf + bev_d) for p in poly]
    pts += [U(*p, yb - bev_d) for p in poly] + [U(*shr(p, bev_px * shrink_back), yb) for p in poly]
    return hull(pts)

def feather(root, tip, w_px, yr, yt, th=.08, bend=8.0, tip_low=.8):
    """Plume bombée : prisme hexagonal arqué (racine, ventre large, épaule), pointe franche sur le bord bas.
    root/tip en pixels ; la pointe est décalée vers le bas de la plume (tip_low)."""
    mx, my = (root[0] + tip[0]) / 2, (root[1] + tip[1]) / 2
    dx, dy = tip[0] - root[0], tip[1] - root[1]; L = math.hypot(dx, dy)
    nx, ny = dy / L, -dx / L                     # perpendiculaire « vers le haut » de l'image
    if ny > 0: nx, ny = -nx, -ny
    def P2(t, off):
        return (root[0] + dx * t + nx * off, root[1] + dy * t + ny * off)
    def D(t): return yr + (yt - yr) * t
    def section(o, u, sc, tk):
        c = cap_dir_to(o)
        v = u.cross(c).normalized()
        if v.z < 0: v = -v
        vz = Vector((0, 0, 1)) - u * u.z
        if vz.length > 1e-3: v = (v * .5 + vz.normalized() * .5).normalized()   # facette haute tournée vers le ciel
        nr = v.cross(u).normalized()
        if nr.dot(c) > 0: nr = -nr
        w = w_px * K / 2 * sc; t2 = th * tk / 2
        return [o + v * w, o + v * w * .25 + nr * t2, o - v * w * .55 + nr * t2, o - v * w,
                o - v * w * .55 - nr * t2, o + v * w * .25 - nr * t2], v, nr
    ts = [(0.0, .8, .8, 0.0), (.34, 1.08, 1.3, bend), (.6, .9, 1.05, bend * .6)]
    pts = [U(*P2(t, off), D(t)) for t, _, _, off in ts]
    b = U(tip[0], tip[1], yt)
    secs = []
    for i, (t, sc, tk, off) in enumerate(ts):
        nxt = pts[i + 1] if i + 1 < len(pts) else b
        prv = pts[i - 1] if i > 0 else pts[0]
        u = (nxt - prv).normalized()
        secs.append(section(pts[i], u, sc, tk))
    _, v2, n2 = secs[-1]; w = w_px * K / 2
    tipp = [b - v2 * w * tip_low, b - v2 * w * tip_low + n2 * th * .1, b - v2 * w * tip_low - n2 * th * .1, b - v2 * w * (tip_low - .3)]
    return merge(hull(secs[0][0] + secs[1][0]), hull(secs[1][0] + secs[2][0]), hull(secs[2][0] + tipp))

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None):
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

def vein(name, target, pix, mat, w=.02, parent=None, closed=False, jump=.06):
    """Filet/veine : polyligne en pixels de la capture, projetée depuis la caméra sur `target`
    (un nom ou une liste). Le tracé est coupé là où il sort de la cible ou saute d'une pièce à l'autre."""
    trees = [BVH[t] for t in (target if isinstance(target, (list, tuple)) else [target])]
    pix = list(pix) + ([pix[0]] if closed else [])
    dense = []
    for a_, b_ in zip(pix, pix[1:]):
        for t_ in range(4): dense.append((a_[0] + (b_[0] - a_[0]) * t_ / 4, a_[1] + (b_[1] - a_[1]) * t_ / 4))
    dense.append(pix[-1]); hits = []
    for (px, py) in dense:
        d = ray(px, py); best = None
        for tr in trees:
            loc, nor, _, dist = tr.ray_cast(CAM_LOC, d)
            if loc is not None and (best is None or dist < best[2]): best = (loc, nor, dist)
        hits.append(None if best is None else (best[0] + best[1] * .007, best[1]))
    parts = []
    for h0, h1 in zip(hits, hits[1:]):
        if h0 is None or h1 is None: continue
        (a, na), (b, nb) = h0, h1
        n = (na + nb).normalized(); t = (b - a); L = t.length
        if L < 1e-4 or L > jump: continue
        t.normalize(); s = n.cross(t).normalized()
        R = Matrix((s, n, t)).transposed()
        bm = block((w, .016, L + w * .9), bev=0)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, R))
    if parts:
        par = parent or (target if isinstance(target, str) else target[0])
        make(name, merge(*parts), mat, parent=par, smooth=False)
    else:
        print("veine vide", name)

def decal(name, target, poly, mat, parent=None, th=.012):
    """Décor plat : polygone en pixels projeté depuis la caméra sur `target`, épaissi selon la normale."""
    tree = BVH[target]; pts = []; nsum = Vector()
    for (px, py) in poly:
        loc, nor, _, _ = tree.ray_cast(CAM_LOC, ray(px, py))
        if loc is None: print("décor hors cible", name, (px, py)); continue
        pts.append(loc); nsum += nor
    n = nsum.normalized()
    make(name, hull([p + n * .003 for p in pts] + [p + n * th for p in pts]), mat, parent=parent or target, smooth=False)

def diamond(name, target, cx, cy, rx, ry, mat, parent=None):
    vein(name, target, [(cx, cy - ry), (cx + rx, cy), (cx, cy + ry), (cx - rx, cy)], mat, w=.014, parent=parent, closed=True)

# ======================================================================= TORSE
YC = -0.30     # face avant du poitrail
make("torso", merge(
    slab([(244, 448), (300, 440), (338, 452), (342, 480), (330, 525), (318, 562), (262, 564), (250, 525), (238, 482)], YC, .18, bev_px=5, bev_d=.05),
    hull([U(284, 455, YC - .08), U(284, 545, YC - .05), U(258, 468, YC), U(314, 468, YC), U(268, 548, YC), U(300, 548, YC)])),
    P)
# plaques du poitrail : deux plaques en V superposées
make("chest_plate_1", hull([U(258, 466, YC - .06), U(330, 464, YC - .06), U(284, 506, YC - .10), U(284, 470, YC - .12),
                            U(262, 476, YC - .02), U(326, 474, YC - .02), U(284, 514, YC - .05)]), P, parent="torso")
make("chest_plate_2", hull([U(266, 508, YC - .05), U(306, 506, YC - .05), U(284, 548, YC - .08), U(284, 512, YC - .10),
                            U(270, 516, YC - .01), U(302, 514, YC - .01), U(284, 554, YC - .03)]), P, parent="torso")
# épaules (blocs violets sous l'écharpe)
make("shoulder_L", slab([(226, 420), (262, 410), (282, 432), (276, 470), (240, 476), (224, 450)], -.12, .22, bev_px=4, bev_d=.04), P, parent="torso")
make("shoulder_R", slab([(318, 428), (392, 418), (432, 430), (440, 455), (420, 472), (340, 470), (318, 452)], -.16, .22, bev_px=4, bev_d=.04), P, parent="torso")
# écharpe crème : deux barres qui se rejoignent en V sur le poitrail, filet doré sur chacune
make("chest_sash_L", segment(U(244, 410, -.20), U(292, 438, -.36), 24 * K, .11, bev=.012, seg=2, up=Vector((0, -1, .6)), ext=(.02, .03)), "cream_sash", parent="torso")
make("chest_sash_R", segment(U(300, 430, -.36), U(378, 398, -.24), 30 * K, .12, bev=.012, seg=2, up=Vector((0, -1, .6)), ext=(.03, .02)), "cream_sash", parent="torso")
vein("sash_line_L", "chest_sash_L", [(250, 404), (268, 414), (286, 428)], G, w=.014)
vein("sash_line_R", "chest_sash_R", [(306, 428), (340, 416), (374, 404)], G, w=.014)
make("sash_clasp", hull([U(275, 418, -.40), U(295, 418, -.40), U(285, 456, -.46), U(285, 426, -.48), U(285, 426, -.34)]), G, parent="chest_sash_L")
# gemme du poitrail
make("chest_gem", hull([U(282, 444, -.42), U(271, 462, -.42), U(293, 462, -.42), U(282, 481, -.42), U(282, 462, -.48), U(282, 462, -.36)]), GEM, parent="torso")
# V dorés (chevrons) du poitrail et ligne centrale
def chevron(name, left, apex, right, y_side, y_apex, w_px=11):
    bl = segment(U(*left, y_side), U(*apex, y_apex), w_px * K, .05, bev=.01, seg=1, up=Vector((0, -1, 0)), ext=(0, .02))
    br = segment(U(*right, y_side), U(*apex, y_apex), w_px * K, .05, bev=.01, seg=1, up=Vector((0, -1, 0)), ext=(0, .02))
    make(name, merge(bl, br), G, parent="torso")
chevron("v_gold_1", (258, 465), (284, 500), (329, 465), YC - .06, YC - .12)
chevron("v_gold_2", (269, 508), (284, 542), (304, 506), YC - .05, YC - .10, w_px=10)
vein("v_gold_spine", "torso", [(284, 548), (283, 562)], G, w=.022)
# ceinture et bassin
YB = -.22
make("belt_gold", slab([(262, 562), (330, 560), (332, 576), (264, 582)], YB - .02, .12, bev_px=2, bev_d=.02), G, parent="torso")
make("hip", slab([(250, 578), (322, 576), (326, 612), (300, 622), (262, 620), (248, 606)], YB, .10, bev_px=3, bev_d=.03), PD, parent="belt_gold")
make("hip_plate", hull([U(273, 580, YB - .03), U(297, 580, YB - .03), U(262, 612, YB - .05), U(304, 612, YB - .05),
                        U(273, 580, YB + .02), U(297, 580, YB + .02), U(262, 616, YB + .02), U(304, 616, YB + .02)]), G, parent="hip")

# ======================================================================= QUEUE : segment violet, segment doré, gemme
make("tail_seg1", tube_px([(278, 614, -.05, 22, 20), (330, 628, -.10, 23, 21), (400, 640, -.15, 22, 20), (436, 642, -.17, 21, 19)], n=8), P, parent="hip")
make("tail_seg2", tube_px([(436, 645, -.17, 17, 15), (400, 662, -.22, 17, 15), (350, 682, -.27, 16, 14), (300, 704, -.32, 15, 13)], n=6, rot=0), G, parent="tail_seg1")
gem_poly = [(288, 681), (308, 703), (288, 743), (265, 719)]
cdir = cap_dir_to(U(287, 712, -.36))
make("tail_tip_gem", slab(gem_poly, -.46, -.36, bev_px=5, bev_d=.02), (GEM, CR, "cuff_red"), parent="tail_seg2",
     mat_fn=lambda p, c: 0 if abs(p.normal.dot(cdir)) > .8 and p.normal.z < .45 else (1 if p.normal.z > .45 else 2))

# ======================================================================= TÊTE : disque noir cerclé, étoile pâle, cornes
HY = -.05
hc = U(309, 352, HY)
ax = -cap_dir_to(hc)                                  # disque tourné vers la caméra
def disc_ring(r_in, r_out, d0, d1, n=24):
    bm = annulus_y(r_in, r_out, d0, d1, 0, 0, n=n, bev=.01, seg=2)
    x = Vector((0, 0, 1)).cross(-ax).normalized(); z = (-ax).cross(x)
    R = Matrix((x, -ax, z)).transposed()
    return place(bm, hc, R)
def disc(r, d0, d1, n=24):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r, depth=d1 - d0)
    bmesh.ops.translate(bm, vec=Vector((0, 0, (d0 + d1) / 2)), verts=bm.verts)
    x = Vector((0, 0, 1)).cross(-ax).normalized(); z = (-ax).cross(x)
    R = Matrix((x, z, -ax)).transposed()
    return place(bm, hc, R)
make("head_core", disc(30 * K, -.02, .16), PD, parent="torso")
make("head_ring", disc_ring(25 * K, 30 * K, -.05, .06), "star_gold", parent="head_core")
make("head_disc", disc(25 * K, -.035, .0), BLK, parent="head_ring", smooth=False)
def spike(tip_px, base_px, half_px, y_tip, y_base, th=.05):
    t = U(*tip_px, y_tip); b = U(*base_px, y_base); u = (t - b).normalized()
    v = u.cross(ax).normalized(); w = half_px * K
    return hull([t, b + v * w, b - v * w, b + ax * th, b - ax * th * .6, b - u * .04])
SY = .02
make("star_top", spike((307, 246), (308, 330), 9, SY, SY), "star_gold", parent="head_ring")
make("star_side_L", spike((238, 351), (282, 352), 8, SY, SY), "star_gold", parent="head_ring")
make("star_side_R", spike((390, 349), (336, 352), 8, SY, SY), "star_gold", parent="head_ring")
make("star_diag_R", spike((372, 388), (332, 372), 5, SY + .02, SY), "star_gold", parent="head_ring")
make("star_diag_L", spike((262, 386), (288, 373), 5, SY + .02, SY), "star_gold", parent="head_ring")
make("star_bottom", spike((309, 410), (309, 376), 7, SY, SY), "star_gold", parent="head_ring")
# cornes de tête en croissant, épaisses, bout franc (derrière le disque)
make("horn_head_L", tube_px([(286, 390, .12, 22), (268, 366, .12, 24), (259, 340, .11, 24), (263, 318, .10, 21),
                             (277, 306, .09, 17), (293, 304, .08, 13), (302, 309, .08, 10)], n=7), P, parent="head_core")
make("horn_head_R", tube_px([(348, 390, .12, 22), (378, 375, .12, 24), (393, 349, .11, 24), (390, 323, .10, 21),
                             (377, 307, .09, 17), (359, 301, .08, 13), (346, 304, .08, 10)], n=7), P, parent="head_core")
vein("horn_tip_L", "horn_head_L", [(268, 310), (284, 303), (298, 306)], GO, w=.022)
vein("horn_tip_R", "horn_head_R", [(374, 303), (358, 299), (346, 303)], GO, w=.022)

# ======================================================================= BRAS LEVÉS en croissant (au-dessus des épaules)
AY = .10
make("arm_up_L", tube_px([(266, 430, AY, 26), (244, 402, AY, 29), (228, 362, AY, 30), (224, 318, AY, 29),
                          (226, 280, AY, 27), (234, 250, AY, 25), (250, 228, AY, 24), (270, 219, AY, 24),
                          (286, 219, AY, 24), (298, 220, AY, 23)], n=8), P, parent="shoulder_L")
make("arm_up_R", tube_px([(406, 430, AY, 26), (430, 402, AY, 29), (445, 362, AY, 30), (449, 318, AY, 29),
                          (446, 280, AY, 27), (436, 250, AY, 25), (421, 228, AY, 24), (404, 214, AY, 24),
                          (390, 214, AY, 24), (380, 216, AY, 23)], n=8), P, parent="shoulder_R")
vein("arm_up_line_L", "arm_up_L", [(228, 240), (216, 262), (212, 288)], GO, w=.013)
vein("arm_up_line_L2", "arm_up_L", [(214, 312), (220, 340), (232, 372)], GO, w=.013)
diamond("arm_up_diamond_L", "arm_up_L", 214, 300, 6, 11, G)
vein("arm_up_line_R", "arm_up_R", [(432, 232), (448, 258), (455, 284)], GO, w=.013)
vein("arm_up_line_R2", "arm_up_R", [(456, 312), (452, 340), (442, 372)], GO, w=.013)
diamond("arm_up_diamond_R", "arm_up_R", 456, 298, 6, 11, G)

# ======================================================================= AILES : plumes arquées en éventail derrière les bras levés
# (racine px, pointe px, largeur px) ; les plumes basses passent devant les plumes hautes
WR = [((420, 207), (513, 207), 24), ((444, 238), (560, 250), 38), ((462, 276), (602, 300), 50), ((470, 324), (613, 345), 56),
      ((462, 374), (614, 408), 60), ((452, 426), (598, 478), 60), ((466, 480), (572, 546), 54), ((480, 520), (540, 602), 46),
      ((498, 545), (526, 614), 34)]
WL = [((222, 228), (170, 232), 26), ((216, 258), (140, 290), 42), ((212, 296), (128, 340), 48), ((214, 338), (130, 392), 52),
      ((220, 384), (144, 444), 50), ((230, 424), (172, 482), 44), ((236, 520), (232, 600), 40)]
def wing(name, feathers, ytip, mat=CR, bend=9):
    bms = [feather(r, t, w * 1.25, .32 - .015 * i, ytip, th=.17, bend=bend) for i, (r, t, w) in enumerate(feathers)]
    make(name, merge(*bms), mat, parent="torso")
wing("wing_R", WR, .62)
wing("wing_L", WL, .30, bend=8)
vein("wing_line_R", "wing_R", [(484, 205), (510, 218), (535, 243), (556, 275), (570, 312), (574, 350), (570, 392), (558, 430),
                                (540, 468), (520, 500), (505, 530)], WG, w=.02, jump=.12)
vein("wing_line_R2", "wing_R", [(495, 262), (505, 300), (508, 345), (500, 395), (490, 430)], WG, w=.016, jump=.12)
for i, (cx, cy) in enumerate(((448, 220), (506, 246), (544, 296), (556, 357), (500, 422), (520, 472))):
    diamond("wing_mark_R%d" % i, "wing_R", cx, cy, 6, 5, WG, parent="wing_R")
for i, pl in enumerate(([(160, 262), (152, 284), (150, 300)], [(150, 306), (142, 330), (140, 346)], [(150, 350), (142, 378), (142, 396)],
                        [(160, 398), (154, 426), (156, 446)], [(180, 438), (176, 462), (180, 482)])):
    vein("wing_line_L%d" % i, "wing_L", pl, WG, w=.018, jump=.12, parent="wing_L")
for i, (cx, cy) in enumerate(((185, 228), (172, 300), (168, 380))):
    diamond("wing_mark_L%d" % i, "wing_L", cx, cy, 5, 5, WG, parent="wing_L")

# ======================================================================= BRAS INFÉRIEURS : bras en L, gros gantelet, bracelet, main
def finger(pts, r):
    """Doigt épais : base -> phalange -> bout arrondi. pts = [(px,py,y)]*3 ; r en pixels."""
    if len(pts) == 3:
        a, m, t = pts
        tip_in = (t[0] + (m[0] - t[0]) * .25, t[1] + (m[1] - t[1]) * .25, t[2] + (m[2] - t[2]) * .25)
        return tube_px([(*a, r), (*m, r * 1.04), (*tip_in, r * .92), (*t, r * .5)], n=8)
    a, m, k, t = pts                                  # doigt recourbé : base, jointure, phalange, bout
    return tube_px([(*a, r), (*m, r * 1.05), (*k, r * .95), (*t, r * .6)], n=8)

# droit (image) : épaule -> coude dehors, gantelet vers l'intérieur, bracelet large, main aux doigts levés
make("arm_low_R", tube_px([(405, 446, .0, 14, 13), (445, 452, .0, 15, 14), (460, 470, .0, 15, 14), (464, 492, -.0, 15, 14)], n=6), P, parent="shoulder_R")
make("arm_low_band_R", ring_on(U(442, 452, .0), (U(448, 452, 0) - U(430, 452, 0)), 13 * K, 17 * K, .035), CR, parent="arm_low_R")
make("gauntlet_R", hull([U(470, 455, .12), U(515, 452, .12), U(528, 492, .12), U(522, 540, .12), U(505, 566, .12), U(470, 562, .12),
                         U(478, 462, -.02), U(522, 470, -.02), U(512, 560, -.02), U(470, 566, -.02),
                         U(448, 488, -.10), U(470, 488, -.10), U(470, 562, -.10), U(448, 566, -.10)], bev=.02, seg=1), P, parent="arm_low_R")
wr = U(447, 527, -.12); wax = (U(440, 528, -.14) - U(505, 508, .06)).normalized()
make("arm_low_cuff_R", ring_on(wr, wax, 26 * K, 42 * K, .15, n=12, bev=.012), "cuff_red", parent="gauntlet_R")
make("arm_low_cuff_rim_R", merge(ring_on(wr + wax * .08, wax, 26 * K, 45 * K, .035, n=12, bev=.006),
                                 ring_on(wr - wax * .08, wax, 26 * K, 45 * K, .035, n=12, bev=.006)), G, parent="arm_low_cuff_R")
make("wrist_R", tube([wr - wax * .05, wr + wax * .16], [(28 * K, 28 * K)] * 2, n=10), "hand_dark", parent="arm_low_cuff_R")
make("hand_low_R", hull([U(372, 505, -.26), U(420, 498, -.20), U(432, 548, -.20), U(392, 566, -.26), U(350, 556, -.30), U(348, 520, -.30),
                         U(380, 512, -.36), U(410, 522, -.30), U(400, 552, -.32)], bev=.03, seg=2), "hand_dark", parent="arm_low_cuff_R")
fingers_R = [[(403, 524, -.30), (388, 492, -.36), (370, 476, -.39), (356, 478, -.40)],
             [(374, 544, -.32), (358, 512, -.38), (340, 496, -.41), (327, 500, -.42)],
             [(348, 552, -.32), (334, 528, -.37), (321, 514, -.40), (313, 518, -.41)]]
rings = []
make("finger_low_R", merge(*[finger(f, r) for f, r in zip(fingers_R, (15, 15, 13))]), HM, parent="hand_low_R")
for f, r in zip(fingers_R, (15, 15, 13)):
    a = U(*f[0]); b = U(*f[1])
    rings.append(ring_on(a.lerp(b, .12), b - a, r * K * .95, r * K * 1.18, .03, n=8, bev=.004))
make("finger_rings_R", merge(*rings), CR, parent="finger_low_R")

# gauche (image) : bras en L vers le bas, gantelet, bracelet doré, paume rougeoyante, doigts recourbés vers le haut
make("arm_low_L", tube_px([(246, 452, .0, 14, 13), (200, 452, .0, 17, 16), (168, 456, .0, 22, 18), (166, 500, -.02, 22, 18)], n=6), P, parent="shoulder_L")
make("arm_low_band_L", ring_on(U(167, 466, .0), (0, 0, 1), 22 * K, 26 * K, .035), CR, parent="arm_low_L")
make("gauntlet_L", hull([U(178, 492, .02), U(240, 488, .05), U(290, 520, .05), U(288, 560, .05), U(250, 576, .05), U(196, 566, .02),
                         U(190, 495, -.20), U(255, 492, -.20), U(262, 548, -.20), U(200, 560, -.20)], bev=.02, seg=1), P, parent="arm_low_L")
wl = U(238, 516, -.24); wlax = (U(220, 514, -.32) - U(262, 530, .0)).normalized()
make("arm_low_cuff_L", ring_on(wl, wlax, 20 * K, 32 * K, .07, n=12, bev=.01), G, parent="gauntlet_L")
make("palm_glow_L", hull([U(170, 505, -.34), U(212, 498, -.30), U(232, 520, -.28), U(214, 540, -.32), U(172, 538, -.36), U(195, 520, -.40)], bev=.02, seg=2),
     "palm_glow", parent="arm_low_cuff_L")
make("palm_glow_core_L", hull([U(198, 506, -.40), U(226, 502, -.36), U(238, 520, -.34), U(222, 534, -.38), U(200, 526, -.43)], bev=.015, seg=2),
     "palm_core", parent="palm_glow_L")
make("hand_low_L", hull([U(130, 540, -.36), U(180, 540, -.32), U(236, 548, -.26), U(220, 576, -.28), U(170, 578, -.34), U(128, 560, -.40)],
                        bev=.03, seg=2), "hand_dark", parent="arm_low_cuff_L")
fingers_L = [[(142, 550, -.40), (124, 526, -.44), (116, 506, -.46), (124, 496, -.47)],
             [(172, 566, -.38), (157, 541, -.44), (152, 520, -.46), (160, 511, -.47)],
             [(204, 571, -.34), (194, 548, -.40), (190, 530, -.42), (198, 522, -.43)]]
make("finger_low_L", merge(*[finger(f, r) for f, r in zip(fingers_L, (15, 15, 14))]), HM, parent="hand_low_L")
rings = []
for f, r in zip(fingers_L, (15, 15, 14)):
    a = U(*f[0]); b = U(*f[1])
    rings.append(ring_on(a.lerp(b, .12), b - a, r * K * .95, r * K * 1.18, .03, n=8, bev=.004))
make("finger_rings_L", merge(*rings), CR, parent="finger_low_L")

# ======================================================================= parentage (matrices à jour d'abord)
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4), "camera:", tuple(round(c, 3) for c in CAM_LOC))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "djinn_soleil_noir.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)], "lo:", [round(x, 2) for x in lo], "hi:", [round(x, 2) for x in hi])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 64
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 0.78, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = .12
wn = world.node_tree.nodes; wl_ = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.27, 0.53, 0.72, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl_.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl_.new(wn["Background"].outputs[0], mix.inputs[1])
wl_.new(sky.outputs[0], mix.inputs[2]); wl_.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 30
chk.inputs["Color1"].default_value = (.20, .25, .40, 1); chk.inputs["Color2"].default_value = (.23, .28, .45, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 3.0; sun.color = (1.0, .88, .72); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(30), 0, math.radians(30))
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

def shoot(name, cam_ob, res, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = transparent
    ground.is_shadow_catcher = transparent
    scene.camera = cam_ob; scene.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)

if "capture" in only:
    cam = bpy.data.cameras.new("cam_capture"); cam.sensor_fit = "VERTICAL"; cam.angle_y = math.radians(FOV)
    co = bpy.data.objects.new("cam_capture", cam); scene.collection.objects.link(co)
    co.location = CAM_LOC; co.rotation_euler = (math.radians(90 - PITCH), 0, math.radians(YAW))
    shoot("capture_alpha", co, RES, transparent=True)
    shoot("capture", co, RES)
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
