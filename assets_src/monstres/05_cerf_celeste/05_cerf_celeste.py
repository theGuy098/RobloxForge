# Cerf céleste (fiche 05) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 05_cerf_celeste.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
#   vues : capture (même cadrage que reference.jpg), face, profil, dessus, trois_quarts
#
# Méthode : la caméra de la capture est créée d'abord ; chaque pièce est décrite par des points mesurés
# en pixels sur reference.jpg (u, v) et une position latérale x (côté caméra = +X), puis « dé-projetée »
# sur le plan x = cte. La silhouette vue par la caméra de capture suit donc les mesures pixel par pixel,
# et l'épaisseur est donnée par des sections elliptiques (tubes) ou des profils extrudés (hull).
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
coll = bpy.data.collections.new("monster_05_cerf_celeste")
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
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[finish]
    if finish == "metal": b.inputs["Metallic"].default_value = .35; b.inputs["Roughness"].default_value = .45
    if finish == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    M[mid] = m
    return m

EMIT = {"hoof_cyan": .3, "orb_cyan": .9, "constel_gold": 1.4, "sparkle_white": 1.5}
SHOWN = {"gold": "#DE9A34", "planet_purple": "#6E36BE"}   # teinte affichée corrigée pour retrouver la capture
for c in spec["palette"]:
    new_mat(c["id"], SHOWN.get(c["id"], c["hex"]), c["finish"], EMIT.get(c["id"], 1.0))
# nuances visibles sur la capture, absentes de la palette (signalées dans le rapport)
new_mat("fur_lavender", "#B9A0E8", "matte")     # ruban haut de la crinière et queue
new_mat("fur_chest", "#C0AAEA", "matte")        # poitrail lavande
new_mat("ear_inner", "#B45EE0", "matte")        # intérieur d'oreille violet vif

def gradient_mat(mid, stops, emit=0.0):
    """Dégradé vertical sur la boîte de l'objet (z généré 0 = bas, 1 = haut) : pattes et sabots."""
    m = bpy.data.materials.new("mat_" + mid); nt = m.node_tree
    b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .7
    geo = nt.nodes.new("ShaderNodeTexCoord"); sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB"); mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = 0.0; mr.inputs["From Max"].default_value = 1.0
    nt.links.new(geo.outputs["Generated"], sep.inputs[0]); nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    nt.links.new(mr.outputs["Result"], ramp.inputs["Fac"]); nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    if emit:
        nt.links.new(ramp.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = emit
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = stops[0][0], hex_lin(stops[0][1])
    els[1].position, els[1].color = stops[-1][0], hex_lin(stops[-1][1])
    for pos, hx in stops[1:-1]:
        e = els.new(pos); e.color = hex_lin(hx)
    M[mid] = m
    return m

gradient_mat("leg_gradient", [(0.0, "#A688F2"), (0.18, "#8460D8"), (0.42, "#4A3282"), (0.62, "#30204F"), (1.0, "#30204F")])
gradient_mat("hoof_gradient", [(0.0, "#C4ECF4"), (0.45, "#A6E2EE"), (0.8, "#90D8EA"), (0.92, "#9C8EE6"), (1.0, "#8466D2")], emit=.12)

# ======================================================================= caméra de la capture (créée d'abord : sert à placer les pièces)
# Calée sur reference.jpg (640x950) : horizon à v=215 -> inclinaison 11.3° pour un champ de 40° ;
# le haut de la planète est sur l'horizon -> caméra à 2.6 m (hauteur du cerf).
# Le cerf est vu presque de profil, côté +X, un peu de face (lacet 70°). Origine du monde = point du sol vu en (360, 770).
CAP = dict(res=(640, 950), fov=40, height=2.6, pitch=11.3, yaw=70.0, ground_px=(360, 770), shift=(0.0, 0.0))
W_, H_ = CAP["res"]
F_ = (H_ / 2) / math.tan(math.radians(CAP["fov"] / 2))
R_CAM = Euler((math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))).to_matrix()

def _dir(u, v):
    d = Vector(((u - W_ / 2) / F_ + CAP["shift"][0] * W_ / F_ * 0, -(v - H_ / 2) / F_, -1.0))
    return (R_CAM @ d).normalized()

_d0 = _dir(*CAP["ground_px"]); _t0 = CAP["height"] / -_d0.z
CAP["loc"] = Vector((0, 0, CAP["height"])) - Vector((_d0.x * _t0, _d0.y * _t0, 0))
CAM_FWD = R_CAM @ Vector((0, 0, -1))

def ray(u, v):
    return CAP["loc"], _dir(u, v)

def P(uv, x0):
    """Point 3D vu au pixel uv de la capture, sur le plan latéral x = x0."""
    o, d = ray(*uv); t = (x0 - o.x) / d.x; return o + d * t

def G(uv, z0=0.0):
    o, d = ray(*uv); t = (z0 - o.z) / d.z; return o + d * t

def px_m(px, p):
    """Longueur en mètres d'un nombre de pixels à la profondeur du point p."""
    return px * (Vector(p) - CAP["loc"]).dot(CAM_FWD) / F_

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

def torus(Rr, r, center, R=None, n=24, m=6):
    bm = bmesh.new(); vs = []
    for i in range(n):
        a = 2 * math.pi * i / n; ring = []
        for j in range(m):
            b = 2 * math.pi * j / m; rr = Rr + r * math.cos(b)
            ring.append(bm.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b))))
        vs.append(ring)
    for i in range(n):
        for j in range(m):
            i2, j2 = (i + 1) % n, (j + 1) % m
            bm.faces.new((vs[i][j], vs[i2][j], vs[i2][j2], vs[i][j2]))
    return place(bm, center, R)

def cyl_z(r1, r2, h, center, n=12):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=h)
    return place(bm, center)

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def _lerp2(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

def tube(secs, n=8, rot=0.0):
    """Volume tendu le long d'une suite de sections. Section = (a_uv, b_uv, x, w) : a et b sont les deux bords
    de la silhouette vus sur la capture, x le plan latéral, w la demi-épaisseur vers/loin de la caméra.
    Les sections sont des ellipses : le contour vu de la caméra de capture passe exactement par a et b."""
    bm = bmesh.new(); rings = []
    for (a, b, x, w) in secs:
        mid = _lerp2(a, b, .5); ha = ((a[0] - b[0]) / 2, (a[1] - b[1]) / 2)
        if abs(ha[0]) + abs(ha[1]) < 1e-6 and w < 1e-6:
            rings.append([bm.verts.new(P(mid, x))]); continue
        ring = []
        for k in range(n):
            th = 2 * math.pi * k / n + rot
            uv = (mid[0] + ha[0] * math.cos(th), mid[1] + ha[1] * math.cos(th))
            ring.append(bm.verts.new(P(uv, x + w * math.sin(th))))
        rings.append(ring)
    for A, B in zip(rings, rings[1:]):
        if len(A) == 1 and len(B) == 1: continue
        if len(A) == 1:
            for k in range(n): bm.faces.new((A[0], B[k], B[(k + 1) % n]))
        elif len(B) == 1:
            for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[0]))
        else:
            for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]))
    for E in (rings[0], rings[-1]):
        if len(E) > 2: bm.faces.new(E)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def vtube(u_pairs, x, w, n=8):
    """Tube vertical (pattes) : [(v, u_gauche, u_droite)] ; x et w scalaires ou listes."""
    xs = x if isinstance(x, (list, tuple)) else [x] * len(u_pairs)
    ws = w if isinstance(w, (list, tuple)) else [w] * len(u_pairs)
    return tube([((ul, v), (ur, v), xx, ww) for (v, ul, ur), xx, ww in zip(u_pairs, xs, ws)], n=n)

def htube(v_pairs, x, w, n=8):
    """Tube horizontal (rubans, corps, bois) : [(u, v_haut, v_bas)]."""
    xs = x if isinstance(x, (list, tuple)) else [x] * len(v_pairs)
    ws = w if isinstance(w, (list, tuple)) else [w] * len(v_pairs)
    return tube([((u, vt), (u, vb), xx, ww) for (u, vt, vb), xx, ww in zip(v_pairs, xs, ws)], n=n)

def slab(poly, x0, w, shrink=.72, layers=((1.0, 0.0),)):
    """Profil plat (polygone pixel convexe) extrudé de part et d'autre du plan x0, bords en biseau."""
    cu = sum(p[0] for p in poly) / len(poly); cv = sum(p[1] for p in poly) / len(poly)
    pts = [P(p, x0) for p in poly]
    for s in (-1, 1):
        for p in poly:
            q = (cu + (p[0] - cu) * shrink, cv + (p[1] - cv) * shrink)
            pts.append(P(q, x0 + s * w))
    return hull(pts)

def cone_to(base_a, base_b, tip, x_base, x_tip, w, n=6):
    """Dard (tine) : base entre deux pixels, pointe en tip."""
    return tube([(base_a, base_b, x_base, w), (tip, tip, x_tip, 0.0)], n=n)

def ptube(path, widths, x, w, n=8):
    """Tube le long d'un chemin pixel (rubans en flamme, bois courbes) : largeur pixel perpendiculaire au chemin."""
    xs = x if isinstance(x, (list, tuple)) else [x] * len(path)
    ws = w if isinstance(w, (list, tuple)) else [w] * len(path)
    secs = []
    for i, (p, wd) in enumerate(zip(path, widths)):
        a = path[max(i - 1, 0)]; b = path[min(i + 1, len(path) - 1)]
        du, dv = b[0] - a[0], b[1] - a[1]; L = math.hypot(du, dv) or 1
        nu, nv = -dv / L, du / L
        if nv > 0: nu, nv = -nu, -nv          # a = bord haut
        secs.append(((p[0] + nu * wd / 2, p[1] + nv * wd / 2), (p[0] - nu * wd / 2, p[1] - nv * wd / 2), xs[i], ws[i]))
    return tube(secs, n=n)

def hoof(v0, l0, r0, v1, l1, r1, x, w, toe=10):
    """Sabot de cristal : deux onglons fendus (avant plus bas), haut étroit, pointe vers l'avant (gauche)."""
    parts = []
    for (f0, f1), dv, sx in (((0.0, .56), 0, .4), ((.48, 1.0), -6, -.4)):
        ul0 = l0 + (r0 - l0) * f0; ur0 = l0 + (r0 - l0) * f1
        ul1 = l1 + (r1 - l1) * f0 - toe * (1 - f0) * .3; ur1 = l1 + (r1 - l1) * f1
        vm = (v0 + v1) / 2
        parts.append(vtube([(v0, ul0 + 1, ur0 - 1), (vm, (ul0 + ul1) / 2 - 2, (ur0 + ur1) / 2), (v1 + dv, ul1, ur1)],
                           [x + sx * w * .2] * 3, [w * .8, w, w * .9], n=6))
    return merge(*parts)

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(18)   # style low-poly facetté de la capture : seuls les biseaux très doux sont lissés

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for v in bm.verts:                      # sabots posés exactement sur le sol (z = 0)
        if v.co.z < 0: v.co.z = 0.0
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
    tree = BVH[target]; out = []
    for uv in poly:
        o, d = ray(*uv)
        loc, nor, _, _ = tree.ray_cast(o, d)
        if loc is None: print("hors cible", target, uv); continue
        out.append((loc, nor))
    return out

def decal(name, target, poly, mat, parent=None, th=.012, lift=.003):
    """Décor plat (œil, truffe, marque) : polygone pixel projeté depuis la caméra sur `target`."""
    hits = _proj_pts(target, poly)
    n = sum((h[1] for h in hits), Vector()).normalized()
    make(name, hull([p + n * lift for p, _ in hits] + [p + n * th for p, _ in hits]), mat, parent=parent or target, smooth=False)

def line_on(name, target, pts, mat, w=.014, parent=None):
    """Trait continu (constellation, veine) : points pixel projetés sur `target`, densifiés."""
    dense = []
    for a, b in zip(pts, pts[1:]):
        for t in range(4): dense.append(_lerp2(a, b, t / 4))
    dense.append(pts[-1])
    hits = [(p + nn * .007, nn) for p, nn in _proj_pts(target, dense)]
    parts = []
    for (a, na), (b, nb) in zip(hits, hits[1:]):
        nrm = (na + nb).normalized(); t = b - a; L = t.length
        if L < 1e-4: continue
        t.normalize(); s = nrm.cross(t).normalized()
        R = Matrix((s, nrm, t)).transposed()
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=Vector((w, .01, L + w * .9)), verts=bm.verts)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, R))
    make(name, merge(*parts), mat, parent=parent or target, smooth=False)

def star_on(name, target, uv, r_px, mat, parent=None, pts=4, inner=.45):
    """Étoile plate à branches posée sur la surface (projetée depuis la caméra)."""
    hits = _proj_pts(target, [uv])
    if not hits: return
    p, nrm = hits[0]; p = p + nrm * .01
    r = px_m(r_px, p)
    s = nrm.cross(Vector((0, 0, 1))).normalized(); up = s.cross(nrm).normalized()
    bm = bmesh.new(); vs = []
    for k in range(pts * 2):
        a = math.pi * k / pts + math.pi / 2; rr = r if k % 2 == 0 else r * inner
        vs.append(bm.verts.new(p + (s * math.cos(a) + up * math.sin(a)) * rr))
    c0 = bm.verts.new(p + nrm * .006)
    for k in range(len(vs)): bm.faces.new((vs[k], vs[(k + 1) % len(vs)], c0))
    make(name, bm, mat, parent=parent or target, smooth=False)

# ======================================================================= CORPS : poitrail lavande + tronc violet nuit
XB = 0.0
make("body_core", htube([(290, 470, 592), (330, 478, 584), (380, 484, 586), (420, 488, 582), (448, 497, 572),
                         (462, 512, 558), (468, 530, 545)], XB, [.30, .32, .33, .32, .28, .2, .1], n=10), "fur_dark")
make("chest", htube([(178, 500, 535), (190, 472, 572), (215, 452, 600), (250, 448, 614), (285, 458, 606), (310, 468, 596)],
                    XB, [.12, .24, .30, .32, .31, .3], n=10), "fur_chest", parent="body_core")
make("collar", slab([(179, 505), (185, 476), (198, 458), (212, 455), (206, 490), (198, 528), (190, 548), (181, 536)],
                    XB + .1, .14, shrink=.78), "fur_light", parent="chest")
make("neck", tube([((214, 444), (286, 436), 0.0, .17), ((205, 472), (300, 462), 0.0, .22), ((205, 496), (300, 488), 0.0, .26)], n=8),
     "fur_chest", parent="chest")
make("throat", slab([(204, 444), (250, 449), (248, 470), (214, 478)], .07, .1, shrink=.75), "fur_light", parent="neck")

# ======================================================================= CRINIÈRE : deux rubans en flamme + queue
def under_purple(p, c):
    return 1 if p.normal.z < -.35 else 0

LOW = [(238, 566), (250, 545), (268, 512), (295, 490), (330, 478), (365, 480), (395, 488), (418, 488), (428, 476), (434, 462)]
make("mane_ribbon_low", ptube(LOW, [30, 44, 50, 46, 42, 38, 32, 26, 14, 2], [.2, .2, .19, .18, .17, .16, .15, .13, .11, .1],
                              [.14, .17, .19, .2, .19, .18, .16, .12, .07, .02]),
     ("fur_light", "fur_purple"), parent="body_core", mat_fn=under_purple)
UP = [(262, 458), (290, 450), (320, 447), (350, 453), (385, 463), (415, 470), (440, 470), (468, 468), (492, 462), (507, 452), (513, 438), (514, 422)]
make("mane_ribbon_up", ptube(UP, [26, 34, 38, 34, 32, 30, 34, 50, 44, 34, 20, 3],
                             [.06, .05, .02, 0, -.02, -.04, -.06, -.08, -.1, -.1, -.1, -.1],
                             [.2, .24, .26, .26, .25, .23, .21, .18, .14, .1, .06, .02]),
     ("fur_lavender", "fur_purple"), parent="body_core", mat_fn=under_purple)
make("mane_tuft", slab([(262, 446), (276, 430), (302, 424), (334, 428), (342, 446), (306, 462), (270, 468)], .12, .18, shrink=.7),
     "fur_lavender", parent="mane_ribbon_up")
make("mane_flame_tip", tube([((418, 455), (440, 452), .05, .06), ((427, 440), (443, 440), .05, .04), ((436, 427), (437, 427), .05, 0)], n=6),
     "fur_lavender", parent="mane_ribbon_up")

# ======================================================================= TÊTE
HEAD = [(193, 437), (196, 424), (211, 392), (224, 383), (262, 380), (286, 390), (288, 424), (272, 441), (250, 451), (220, 449), (201, 446)]
make("head", slab(HEAD, 0.0, .13, shrink=.55), "fur_light", parent="neck")
make("muzzle", slab([(193, 437), (196, 424), (208, 416), (225, 420), (228, 440), (212, 448), (200, 446)], .04, .07, shrink=.75),
     "fur_light", parent="head")
make("nose", slab([(192, 436), (196, 425), (211, 424), (213, 432), (201, 439)], .07, .035, shrink=.7), "nose_dark", parent="muzzle", smooth=False)
decal("eye_line", "head", [(235, 418), (244, 408), (258, 404), (270, 403), (266, 413), (252, 422), (240, 423)], "eye_dark", parent="head", th=.010)
decal("eye_lid", "head", [(241, 416), (249, 410), (262, 408), (262, 412), (252, 418)], "fur_light", parent="eye_line", th=.016)
EAR_N = [(274, 390), (320, 385), (382, 381), (373, 393), (342, 408), (312, 422), (283, 426)]
make("ear_near", slab(EAR_N, .17, .035, shrink=.8), "fur_dark", parent="head")
make("ear_near_inner", slab([(287, 397), (330, 391), (368, 389), (346, 402), (318, 413), (296, 417)], .205, .012, shrink=.9),
     "ear_inner", parent="ear_near")
make("ear_far", slab([(186, 364), (203, 367), (217, 386), (212, 400), (197, 394)], .03, .03, shrink=.8), "ear_inner", parent="head")
make("head_horn", slab([(220, 400), (228, 386), (240, 376), (250, 388), (247, 402)], .15, .05, shrink=.5), "gold", parent="head")

# ======================================================================= PATTES (proche = +X, lointaine = -X)
XN, XF = .17, -.17
LEGW = .085
make("leg_front_near", vtube([(575, 206, 262), (605, 214, 258), (640, 226, 262), (680, 228, 265), (705, 230, 268)], XN, LEGW),
     "leg_gradient", parent="chest")
_ec = P((255, 615), XN + .04); _sr = CAM_FWD.cross(Vector((0, 0, 1))).normalized(); _up = _sr.cross(CAM_FWD).normalized()
_eb = sphere((1, 1, 1), (0, 0, 0), seg=10, rings=6)
bmesh.ops.transform(_eb, matrix=Matrix((_sr * px_m(46, _ec), CAM_FWD * .09, _up * px_m(17, _ec))).transposed().to_4x4(), verts=_eb.verts)
make("elbow_front", place(_eb, _ec),
     "fur_dark", parent="leg_front_near")
make("hoof_front_near", hoof(748, 220, 274, 797, 206, 268, XN, .09), "hoof_gradient", parent="leg_front_near", smooth=False)
make("hoof_front_near_cuff", hoof(696, 231, 269, 758, 220, 280, XN - .03, .09), "hoof_gradient", parent="hoof_front_near", smooth=False)
make("leg_front_far", vtube([(590, 214, 256), (640, 230, 262), (700, 234, 268)], XF, LEGW), "leg_gradient", parent="chest")
make("hoof_front_far", hoof(696, 234, 270, 760, 222, 276, XF, .09), "hoof_gradient", parent="leg_front_far", smooth=False)
make("leg_rear_far", vtube([(570, 336, 386), (600, 340, 375), (640, 327, 352), (680, 315, 340), (700, 307, 333)], XF, LEGW),
     "leg_gradient", parent="body_core")
make("hoof_rear_far", hoof(694, 306, 334, 741, 280, 334, XF, .085), "hoof_gradient", parent="leg_rear_far", smooth=False)
make("leg_rear_near", vtube([(545, 392, 466), (575, 400, 470), (600, 420, 480), (620, 448, 496), (640, 470, 508), (660, 484, 512),
                             (680, 488, 514), (703, 489, 519)], XN, [.15, .15, .13, .11, .09, .085, .085, .085]),
     "leg_gradient", parent="body_core")
make("hoof_rear_near", hoof(702, 490, 521, 764, 466, 523, XN, .09), "hoof_gradient", parent="leg_rear_near", smooth=False)

# ======================================================================= CONSTELLATION (flanc +X) et éclat
STARS = [(340, 547), (357, 537), (380, 540), (362, 562), (403, 530), (423, 523), (427, 558), (447, 540)]
line_on("constel_line_1", "body_core", [(336, 550), (340, 547), (357, 537), (380, 540), (403, 530), (423, 523), (447, 540)], "constel_gold", w=.012)
line_on("constel_line_2", "body_core", [(380, 540), (362, 562)], "constel_gold", w=.012)
line_on("constel_line_3", "body_core", [(423, 523), (427, 558)], "constel_gold", w=.012)
line_on("constel_line_4", "body_core", [(380, 540), (404, 549), (427, 558)], "constel_gold", w=.012)
for i, uv in enumerate(STARS):
    star_on("star_%d" % i, "body_core", uv, 7 if i in (2, 5) else 5, "constel_gold", parent="constel_line_1")
_sp = P((533, 633), .45); _r = px_m(22, _sp)
_s = CAM_FWD.cross(Vector((0, 0, 1))).normalized(); _u = _s.cross(CAM_FWD).normalized()
_bm = bmesh.new(); _vs = []
for k in range(8):
    a = math.pi * k / 4 + math.pi / 2; rr = _r if k % 2 == 0 else _r * .25
    _vs.append(_bm.verts.new(_sp + (_s * math.cos(a) + _u * math.sin(a)) * rr))
_c1 = _bm.verts.new(_sp - CAM_FWD * _r * .25); _c2 = _bm.verts.new(_sp + CAM_FWD * _r * .25)
for k in range(8):
    _bm.faces.new((_vs[k], _vs[(k + 1) % 8], _c1)); _bm.faces.new((_vs[(k + 1) % 8], _vs[k], _c2))
make("sparkle_1", _bm, "sparkle_white", parent="leg_rear_near", smooth=False)

# ======================================================================= BOIS DORÉS : poutre proche, bois gauche dressé, croissant droit
BEAM = [(166, 336, 380), (200, 341, 380), (255, 355, 383), (300, 350, 380), (340, 347, 378), (380, 349, 380), (420, 352, 384),
        (460, 353, 390), (495, 353, 392), (530, 351, 382), (558, 347, 372), (575, 341, 363)]
BX = [.02, .12, .26, .34, .38, .40, .40, .38, .34, .28, .22, .18]
make("antler_beam", htube(BEAM, BX, [.07, .065, .055, .05, .05, .05, .05, .05, .05, .045, .04, .03], n=6), "gold", parent="head")
make("antler_tip_r", ptube([(568, 356), (573, 340), (572, 328), (569, 316)], [20, 14, 9, 1], .18, [.03, .025, .02, 0], n=6),
     "gold", parent="antler_beam")
tines = [ptube([(234, 357), (234, 340), (237, 327), (242, 316)], [26, 16, 9, 1], [.24, .23, .22, .21], [.035, .025, .015, 0], n=6),
         ptube([(296, 355), (298, 340), (302, 328), (308, 319)], [26, 16, 9, 1], [.33, .32, .31, .3], [.032, .024, .014, 0], n=6),
         ptube([(352, 352), (364, 336), (371, 320), (372, 309)], [28, 18, 10, 1], [.39, .38, .37, .36], [.035, .025, .015, 0], n=6)]
make("antler_tines", merge(*tines), "gold", parent="antler_beam")
fork = [ptube([(446, 382), (452, 398), (457, 410)], [20, 16, 12], .36, .03, n=6),
        cone_to((448, 402), (462, 414), (525, 402), .35, .3, .022),
        cone_to((446, 404), (458, 418), (420, 418), .35, .36, .02)]
make("antler_fork", merge(*fork), "gold", parent="antler_beam")
make("antler_left", tube([((165, 372), (214, 374), -.08, .06), ((172, 340), (215, 338), -.08, .05), ((183, 302), (209, 304), -.06, .04),
                          ((198, 276), (221, 280), -.1, .035), ((224, 260), (244, 266), -.13, .03)], n=6), "gold", parent="head")
make("antler_knot", slab([(160, 350), (182, 334), (210, 340), (214, 372), (190, 384), (166, 382)], -.08, .07, shrink=.7), "gold", parent="antler_left")
make("antler_ball", sphere(px_m(16, P((237, 257), -.14)), P((237, 257), -.14), seg=10, rings=6), "gold", parent="antler_left")
make("antler_left_tines", merge(cone_to((244, 252), (254, 258), (275, 226), -.14, -.14, .016),
                                cone_to((168, 352), (178, 372), (149, 371), -.06, -.06, .022),
                                cone_to((174, 374), (188, 386), (157, 395), -.04, -.04, .022)), "gold", parent="antler_left")
make("antler_right", tube([((494, 374), (524, 376), .34, .045), ((501, 330), (528, 327), .26, .04), ((491, 296), (514, 286), .12, .035),
                           ((465, 268), (485, 256), -.02, .028), ((438, 253), (454, 242), -.1, .02), ((415, 232), (416, 232), -.16, 0)], n=6),
     "gold", parent="antler_beam")
def wire(pts, xs, r_px=2.2):
    secs = []
    for (uv, x) in zip(pts, xs):
        rr = px_m(r_px, P(uv, x))
        secs.append(((uv[0], uv[1] - r_px), (uv[0], uv[1] + r_px), x, rr))
    return tube(secs, n=5)
make("antler_wire_up", wire([(250, 254), (300, 249), (340, 248), (375, 251), (420, 258), (470, 277), (512, 302)],
                            [-.15, -.3, -.4, -.42, -.4, -.25, .1]), "gold", parent="antler_left")
make("antler_wire_low", wire([(216, 307), (280, 318), (340, 326), (420, 331), (478, 332)], [-.07, -.25, -.33, -.25, .05]), "gold", parent="antler_left")
_orb = P((488, 330), .1)
make("orb_cyan", sphere(px_m(13, _orb), _orb, seg=6, rings=4), "orb_cyan", parent="antler_right", smooth=False)

# ======================================================================= PLANÈTE à anneau, au centre de l'anneau doré
PC = P((337, 258), -.1); PR = px_m(35, PC)
make("planet_core", sphere((PR, PR, PR * .94), PC, seg=12, rings=8), "planet_purple", parent="antler_wire_up", smooth=False)
make("planet_belt", torus(PR * 1.0, px_m(4, PC), PC + Vector((0, 0, px_m(6, PC))), n=16, m=4), "planet_ring", parent="planet_core", smooth=False)
make("planet_cap", cyl_z(px_m(20, PC), px_m(16, PC), px_m(8, PC), PC + Vector((0, 0, PR * 1.0)), n=12), "planet_ring", parent="planet_core", smooth=False)
_axis = CAM_FWD.cross(Vector((0, 0, 1))).normalized()
R_RING = Matrix.Rotation(math.radians(-30), 3, _axis)
make("planet_ring", torus(px_m(64, PC), px_m(4, PC), P((339, 250), -.1), R=R_RING, n=28, m=4), "planet_ring", parent="planet_core", smooth=False)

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
world.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.80, 0.88, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.95
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = hex_lin("#86C0DC")
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=600); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 40
chk.inputs["Color1"].default_value = hex_lin("#5A6078"); chk.inputs["Color2"].default_value = hex_lin("#646A82")
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 4.0; sun.color = (1.0, .97, .93); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun)
so.rotation_euler = Vector((.15, -.65, .85)).normalized().to_track_quat('Z', 'Y').to_euler()   # lumière venant d'avant (gauche de l'image), en hauteur
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "cerf_celeste.blend"))

def shoot(name, cam_ob, res, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = transparent
    ground.is_shadow_catcher = transparent
    scene.camera = cam_ob; scene.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)

if "capture" in only:
    cam = bpy.data.cameras.new("cam_capture"); cam.sensor_fit = "VERTICAL"; cam.angle_y = math.radians(CAP["fov"])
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
