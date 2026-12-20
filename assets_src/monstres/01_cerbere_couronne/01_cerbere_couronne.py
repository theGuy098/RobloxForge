# Cerbère 01 (trois têtes couronnées) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 01_cerbere_couronne.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
#   vues : capture (même cadrage que reference.jpg), face, profil, dessus, trois_quarts
# Les pièces sont placées à partir de mesures en pixels de la capture : P(u, v, y) renvoie le point 3D vu au pixel (u, v)
# de la caméra de capture sur le plan de profondeur y ; G(u, v) le point du sol (z = 0) vu à ce pixel.
import bpy, bmesh, sys, os, json, math, random
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_01_cerbere_couronne")
scene.collection.children.link(coll)

# ======================================================================= matériaux (palette du spec)
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

EMIT = {"gem_green": 0.3, "eye_green": 0.8, "glow_green": 0.85}
M = {}
for c in spec["palette"]:
    m = bpy.data.materials.new("mat_" + c["id"])
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(c["hex"])
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .35, "metal": .3, "emissive": .6}[c["finish"]]
    if c["finish"] == "metal":   # or pâle et satiné de la capture : peu métallique
        b.inputs["Metallic"].default_value = .45; b.inputs["Roughness"].default_value = .35
    if c["finish"] == "emissive":
        if c["id"] == "gem_green":   # gemme facettée : diffus plus sombre, les facettes restent lisibles
            b.inputs["Base Color"].default_value = tuple(x * .45 for x in col[:3]) + (1,)
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = EMIT.get(c["id"], 1.0)
    M[c["id"]] = m

# ======================================================================= caméra de la capture (créée d'abord : sert à placer les pièces)
# Calée sur reference.jpg (640x950) : horizon à v=226, pieds avant à v=760 (gauche) / 790 (droite), médaillon à (340, 540).
CAP = dict(res=(640, 950), fov=40, dist=5.2, height=1.85, pitch=10.85, yaw=12.0, shift=(-72 / 950, 0.0))
CAP["loc"] = Vector((CAP["dist"] * math.sin(math.radians(CAP["yaw"])), -CAP["dist"] * math.cos(math.radians(CAP["yaw"])), CAP["height"]))
scene.render.resolution_x, scene.render.resolution_y = CAP["res"]
cam_cap = bpy.data.cameras.new("cam_capture"); cam_cap.sensor_fit = "VERTICAL"; cam_cap.angle_y = math.radians(CAP["fov"])
cam_cap.shift_x, cam_cap.shift_y = CAP["shift"]
cam_cap_ob = bpy.data.objects.new("cam_capture", cam_cap); scene.collection.objects.link(cam_cap_ob)
cam_cap_ob.location = CAP["loc"]; cam_cap_ob.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
bpy.context.view_layer.update()
_fr = [cam_cap_ob.matrix_world @ v for v in cam_cap.view_frame(scene=scene)]   # TR, BR, BL, TL
_TR, _BR, _BL, _TL = _fr

def ray(u, v):
    W, H = CAP["res"]
    p = _TL + (_TR - _TL) * (u / W) + (_BL - _TL) * (v / H)
    return CAP["loc"], (p - CAP["loc"]).normalized()

def P(u, v, y0):
    """Point 3D vu au pixel (u, v) de la capture, sur le plan de profondeur y = y0."""
    o, d = ray(u, v); t = (y0 - o.y) / d.y; return o + d * t

def G(u, v, z0=0.0):
    """Point 3D vu au pixel (u, v), sur le plan horizontal z = z0 (sol par défaut)."""
    o, d = ray(u, v); t = (z0 - o.z) / d.z; return o + d * t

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

def ico(r, loc, subdiv=1):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r), verts=bm.verts)
    return place(bm, loc)

def prism_on(a, b, r1, r2, n=8, bev=0.02, seg=1, rot=0.0):
    """Prisme/tronc de cône à n pans tendu de a à b (rayons r1 en a, r2 en b)."""
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r1, radius2=r2, depth=L)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=Matrix.Rotation(rot, 3, 'Z'), verts=bm.verts)
    bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
    chamfer(bm, bev, seg)
    return place(bm, a, frame(a, b))

def ring_poly(center, axis, r_in, r_out, thick, n=8, bev=.01, rot=0.0, up=None):
    """Anneau plein à n pans (bracelet, maillon, jante), centré sur center, d'axe axis."""
    bm = bmesh.new(); rings = []
    for (r, h) in ((r_out, -thick / 2), (r_in, -thick / 2), (r_in, thick / 2), (r_out, thick / 2)):
        rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / n + rot), r * math.sin(2 * math.pi * i / n + rot), h)) for i in range(n)])
    for k in range(4):
        A, B = rings[k], rings[(k + 1) % 4]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    chamfer(bm, bev, 1)
    ax = Vector(axis).normalized()
    ref = Vector(up) if up is not None else (Vector((0, 0, 1)) if abs(ax.z) < .9 else Vector((0, 1, 0)))
    x = ref.cross(ax).normalized(); y = ax.cross(x)
    R = Matrix((x, y, ax)).transposed()
    return place(bm, center, R)

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def xform(bm, Mx):
    bmesh.ops.transform(bm, matrix=Mx, verts=bm.verts); return bm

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

def vein(name, target, pts_px, y0, mat, w=.018, parent=None):
    """Veine lumineuse : points en pixels de la capture, projetés depuis la caméra sur `target`."""
    tree = BVH[target]; hits = []
    pts = [P(u, v, y0) for (u, v) in pts_px]
    dense = []
    for a_, b_ in zip(pts, pts[1:]):
        for t_ in range(4): dense.append(a_.lerp(b_, t_ / 4))
    dense.append(pts[-1])
    for p in dense:
        d = cap_dir_to(p)
        loc, nor, _, _ = tree.ray_cast(CAP["loc"], d)
        if loc is None: print("veine hors cible", name, tuple(p)); continue
        hits.append((loc + nor * .007, nor))
    parts = []
    for (a, na), (b, nb) in zip(hits, hits[1:]):
        n = (na + nb).normalized(); t = (b - a); L = t.length
        if L < 1e-4: continue
        t.normalize(); s = n.cross(t).normalized()
        R = Matrix((s, n, t)).transposed()
        bm = block((w, .016, L + w * .9), bev=0)
        bmesh.ops.translate(bm, vec=Vector((0, 0, L / 2)), verts=bm.verts)
        parts.append(place(bm, a, R))
    if parts: make(name, merge(*parts), mat, parent=parent or target, smooth=False)

FD, FM, GO = "fur_dark", "fur_mid", "gold"
rng = random.Random(7)

# ======================================================================= CORPS : torse massif, poitrail, croupe
make("body_core", ico((.74, .80, .58), (0, .22, .93), subdiv=2), FD)
make("chest", ico((.70, .36, .50), (0, -.36, .80), subdiv=2), FD, parent="body_core")
make("rump", ico((.62, .45, .48), (0, .75, .78), subdiv=1), FM, parent="body_core")
make("tail_stub", prism_on((0, 1.12, .95), (0, 1.42, 1.18), .09, .01, n=5, bev=0), FM, parent="rump")
make("neck", ico((.42, .32, .40), (0, -.45, 1.30), subdiv=1), FD, parent="chest")

# ======================================================================= PATTES AVANT : colonnes épaisses, bracelets octogonaux, pieds ronds, 4 griffes
LEG = {
    # côté : (haut de patte, bas de patte (cheville), centre du pied, pixel bas des griffes)
    -1: dict(top=Vector((-.52, -.36, 1.02)), ank=P(210, 641, -.50), paw=None, claw_px=(180, 760)),
    1: dict(top=Vector((.50, -.36, 1.02)), ank=P(510, 663, -.50), paw=None, claw_px=(497, 790)),
}
for s, L in LEG.items():
    k = "L" if s < 0 else "R"
    g = G(*L["claw_px"])                       # avant des griffes, au sol
    paw_c = Vector((g.x - s * .02, g.y + .30, .135))
    L["paw"] = paw_c
    ank = Vector((L["ank"].x, L["ank"].y, .30))
    make("fl_leg_" + k, prism_on(L["top"], ank - Vector((0, 0, .12)), .29, .19, n=8, bev=.05, seg=2, rot=math.pi / 8), FD, parent="chest")
    make("fl_cuff_" + k, ring_poly(ank + Vector((0, 0, -.01)), (0, 0, 1), .175, .228, .22, n=10, bev=.02, rot=math.pi / 10), GO, parent="fl_leg_" + k)
    paw = hull([(paw_c.x + dx, paw_c.y + dy, z) for (dx, dy, z) in
                [(-.23, -.22, 0), (.23, -.22, 0), (-.24, .22, 0), (.24, .22, 0),
                 (-.25, -.24, .10), (.25, -.24, .10), (-.26, .22, .14), (.26, .22, .14),
                 (-.22, -.20, .21), (.22, -.20, .21), (-.21, .18, .27), (.21, .18, .27), (-.12, -.16, .29), (.12, -.16, .29),
                 (-.12, .12, .33), (.12, .12, .33)]], bev=.05, seg=2)
    make("fl_paw_" + k, paw, FD, parent="fl_cuff_" + k)
    claws = []
    for i, dx in enumerate((-.183, -.061, .061, .183)):
        cx, cy = paw_c.x + dx, paw_c.y - .24
        claws.append(hull([(cx, cy - .03, .0), (cx - .058, cy - .01, .085), (cx + .058, cy - .01, .085), (cx - .056, cy + .02, .17),
                           (cx + .056, cy + .02, .17), (cx - .025, cy + .04, .235), (cx + .025, cy + .04, .235),
                           (cx, cy - .055, .12), (cx, cy + .08, .13)]))
    make("fl_claws_" + k, merge(*claws), GO, parent="fl_paw_" + k, smooth=False)

# ======================================================================= PATTES ARRIÈRE (une seule visible, entre les pattes avant)
for s in (-1, 1):
    k = "L" if s < 0 else "R"
    hx, hy = s * .24, .30
    make("rl_leg_" + k, prism_on((hx, hy + .1, .75), (hx, hy, .12), .17, .15, n=8, bev=.03), FD, parent="rump")
    make("rl_paw_" + k, hull([(hx + dx, hy + dy, z) for (dx, dy, z) in
                              [(-.17, -.16, 0), (.17, -.16, 0), (-.17, .18, 0), (.17, .18, 0),
                               (-.16, -.15, .14), (.16, -.15, .14), (-.15, .16, .20), (.15, .16, .20)]], bev=.04, seg=2), FD, parent="rl_leg_" + k)
    claws = []
    for dx in (-.08, 0, .08):
        cx, cy = hx + dx, hy - .17
        claws.append(hull([(cx, cy - .015, .005), (cx - .035, cy, .05), (cx + .035, cy, .05), (cx - .03, cy + .02, .11),
                           (cx + .03, cy + .02, .11), (cx, cy + .04, .15), (cx, cy - .03, .07)]))
    make("rl_claws_" + k, merge(*claws), GO, parent="rl_paw_" + k, smooth=False)

# ======================================================================= CHAÎNES (maillons hexagonaux allongés, du bracelet vers le sol)
def link(a, b, w, th=.035, up=(0, 1, 0)):
    a, b = Vector(a), Vector(b); c = (a + b) / 2; Lh = (b - a).length / 2
    ax = (b - a).normalized()
    pts_out = [(Lh, 0), (Lh * .55, w), (-Lh * .55, w), (-Lh, 0), (-Lh * .55, -w), (Lh * .55, -w)]
    sc_in = .55
    bm = bmesh.new(); rings = []
    for (sc, h) in ((1, -th / 2), (sc_in, -th / 2), (sc_in, th / 2), (1, th / 2)):
        rings.append([bm.verts.new((x * (sc if abs(x) < Lh * .9 else (sc + (1 - sc) * .35)), y * sc, h)) for (x, y) in pts_out])
    for kk in range(4):
        A, B = rings[kk], rings[(kk + 1) % 4]
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((A[i], A[j], B[j], B[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    upv = Vector(up); upv = (upv - ax * upv.dot(ax)).normalized()
    y_ = upv.cross(ax).normalized()
    R = Matrix((ax, upv, ax.cross(upv))).transposed()
    return place(bm, c, R)

for s in (-1, 1):
    k = "L" if s < 0 else "R"
    if s < 0:
        pts = [P(150, 646, -.50), P(118, 668, -.50), G(88, 700, .0)]
        pts[-1].z = .09
    else:
        pts = [P(568, 672, -.50), P(590, 702, -.48), G(628, 748, .0)]
        pts[-1].z = .04
    a0 = Vector(LEG[s]["ank"]); a0.z = .28; a0.x += s * .23
    chain = [link(a0, pts[0], .065, th=.05, up=(0, 1, 0)), link(pts[0], pts[1], .07, th=.05, up=(0, 0, 1)), link(pts[1], pts[2], .075, th=.05, up=(0, 1, 0))]
    make("chain_" + k, merge(*chain), GO, parent="fl_cuff_" + k)

# ======================================================================= CEINTURE : bandeau doré épais en V jusqu'aux épaules + médaillon-roue
def sweep(path, ups, profs, back_hint=Vector((0, 1, 0))):
    """Extrusion d'un profil 2D (a = vers l'arrière, b = vers le haut) le long d'un chemin."""
    bm = bmesh.new(); rings = []; n = len(path)
    for i, c in enumerate(path):
        t = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        up = Vector(ups[i]); up = (up - t * up.dot(t)).normalized()
        bk = t.cross(up)
        if bk.dot(back_hint) < 0: bk = -bk
        rings.append([bm.verts.new(c + bk * a + up * b) for (a, b) in profs[i]])
    m = len(profs[0])
    for i in range(n - 1):
        for j in range(m):
            jj = (j + 1) % m
            bm.faces.new((rings[i][j], rings[i][jj], rings[i + 1][jj], rings[i + 1][j]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

def hit_any(u, v, names):
    o, d = ray(u, v); best = None
    for n in names:
        loc, nor, _, dist = BVH[n].ray_cast(o, d)
        if loc is not None and (best is None or dist < best[1]): best = (loc, dist)
    return best[0] if best else None

def belt_prof(h, d=.14):
    # face avant plate en bas, large pan incliné vers le haut et l'arrière (la face claire de la capture), dos plat
    return [(.015, -h * .5), (0, -h * .38), (0, -h * .02), (d * .55, h * .5), (d, h * .5), (d, -h * .5)]

MED = P(343, 541, -.80)              # centre du médaillon
for s in (-1, 1):
    k = "L" if s < 0 else "R"
    if s < 0:
        px = [(300, 532, -.74), (262, 512, -.70), (226, 490, -.62), (196, 470, -.50)]
        hs = [.17, .20, .24, .28]
    else:
        px = [(386, 542, -.74), (430, 530, -.70), (480, 510, -.62), (546, 482, -.48)]
        hs = [.18, .20, .23, .26]
    path = []
    for (u, v, y) in px:
        h = hit_any(u, v, ("chest", "body_core", "fl_leg_L", "fl_leg_R"))
        path.append(h - cap_dir_to(h) * .15 if h is not None else P(u, v, y))
    ups = [(0, -.25, 1)] * len(path)
    make("belt_band_" + k, sweep(path, ups, [belt_prof(h) for h in hs]), GO, parent="chest")

my = MED.y
make("belt_back", ring_poly(MED + Vector((0, .06, 0)), (0, -1, 0), .0, .22, .03, n=12, bev=0), GO, parent="chest")
make("belt_wheel", ring_poly(MED, (0, -1, 0), .19, .242, .09, n=12, bev=.014, rot=math.pi / 12), GO, parent="belt_back")
make("belt_ring", ring_poly(MED + Vector((0, -.012, 0)), (0, -1, 0), .085, .118, .08, n=10, bev=.012), GO, parent="belt_wheel")
spokes = []
for i in range(8):
    a = 2 * math.pi * i / 8 + math.pi / 8
    d = Vector((math.cos(a), 0, math.sin(a)))
    spokes.append(prism_on(MED + d * .11 + Vector((0, .0, 0)), MED + d * .195, .028, .028, n=4, bev=.006, rot=math.pi / 4))
make("belt_spokes", merge(*spokes), GO, parent="belt_wheel")
gem = hull([MED + Vector((.088 * math.cos(2 * math.pi * i / 10), -.02, .088 * math.sin(2 * math.pi * i / 10))) for i in range(10)] +
           [MED + Vector((.06 * math.cos(2 * math.pi * (i + .5) / 10), -.065, .06 * math.sin(2 * math.pi * (i + .5) / 10))) for i in range(10)] +
           [MED + Vector((0, -.085, 0))])
make("belt_gem", gem, "gem_green", parent="belt_wheel", smooth=False)

# ======================================================================= TÊTES (une tête générique, repère local : yeux à z=0, regarde vers -Y)
def head_geo(pre):
    """Renvoie la liste (nom, bmesh local, matériau, lisse) d'une tête (unités : m ; yeux à z=0, regarde vers -Y)."""
    out = []
    def add(n, bm, m, sm=True): out.append((pre + n, bm, m, sm))
    sym = lambda pts: [(x, y, z) for (x, y, z) in pts] + [(-x, y, z) for (x, y, z) in pts if x != 0]
    add("skull", hull(sym([(.17, -.03, .12), (.10, -.06, .15), (.215, -.01, .0), (.20, .0, -.14), (.15, .03, -.27),
                           (.20, .26, .15), (.23, .22, -.04), (.17, .20, -.28), (0, .30, .19), (0, -.07, .16)]), bev=.02, seg=1), FD)
    add("muzzle", hull(sym([(.075, -.05, .05), (.07, -.20, .0), (.13, -.05, -.06), (.105, -.20, -.07), (.15, -.04, -.14), (.12, -.225, -.14),
                            (.07, -.25, -.11), (0, -.08, .07), (0, -.24, .0)]), bev=.018, seg=1), FD)
    add("nose", hull(sym([(.075, -.23, .005), (.07, -.285, -.015), (.03, -.30, -.085), (.05, -.22, -.09), (0, -.29, -.10), (0, -.21, .03)]), bev=.008, seg=1), FD)
    add("jaw", hull(sym([(.14, .0, -.30), (.13, .02, -.46), (.105, -.19, -.38), (.075, -.20, -.47), (.035, -.225, -.445)]), bev=.018, seg=1), FD)
    add("cheeks", merge(*[hull([(s * .14, -.03, -.12), (s * .10, -.11, -.13), (s * .145, .0, -.32), (s * .10, -.07, -.33),
                                 (s * .15, .06, -.14), (s * .15, .06, -.32)]) for s in (-1, 1)]), FD)
    add("throat", block((.25, .05, .32), (0, -.01, -.27), bev=0), FD)
    add("tongue", hull(sym([(.075, -.03, -.22), (.08, -.17, -.37), (.07, -.0, -.27), (.075, -.15, -.42), (.04, -.19, -.40)]), bev=.012, seg=1), "mouth_red")
    fangs = []
    def fang(x, y, ztop, zbot, w):
        return hull([(x - w / 2, y - w * .45, ztop), (x + w / 2, y - w * .45, ztop), (x - w / 2, y + w * .45, ztop), (x + w / 2, y + w * .45, ztop),
                     (x, y - w * .15, zbot)])
    for s in (-1, 1):
        fangs.append(fang(s * .095, -.19, -.115, -.265, .052))     # crocs supérieurs
        fangs.append(fang(s * .07, -.18, -.44, -.30, .05))         # crocs inférieurs
        fangs.append(fang(s * .024, -.205, -.445, -.35, .038))
    for x in (-.05, -.017, .017, .05):
        fangs.append(fang(x, -.215, -.125, -.17, .028))
    add("fangs", merge(*fangs), "fang_cream", False)
    for s in (-1, 1):
        q = [(s * .205, .065), (s * .085, .012), (s * .09, -.04), (s * .18, -.02)]
        add("eye_" + ("l" if s < 0 else "r"), hull([(x, -.0, z) for x, z in q] + [(x, -.06 - .55 * (.2 - abs(x)), z) for x, z in q]), "eye_green", False)
    # couronne : plaque en losange, gemme, deux ailes facettées
    add("crown_plate", hull([(0, -.11, .275), (-.105, -.11, .13), (.105, -.11, .13), (0, -.11, .0),
                             (0, -.02, .26), (-.10, -.02, .13), (.10, -.02, .13), (0, -.02, .02)], bev=.008, seg=1), GO)
    add("crown_gem", hull([(0, -.13, .25), (-.07, -.13, .135), (.07, -.13, .135), (0, -.13, .025), (0, -.19, .14), (0, -.09, .14),
                           (-.035, -.165, .20), (.035, -.165, .20), (-.035, -.165, .075), (.035, -.165, .075)]), "gem_green", False)
    wings = []
    for s in (-1, 1):
        # aile en chevron : arête haute qui descend vers l'extérieur, pli médian, bout replié vers l'arrière au-dessus de l'œil
        wings.append(hull([(s * .06, -.14, .215), (s * .05, -.13, .03), (s * .14, -.16, .165), (s * .15, -.145, .06),
                           (s * .25, -.07, .105), (s * .245, -.065, .06), (s * .19, -.11, .045),
                           (s * .06, -.03, .22), (s * .06, -.03, .04), (s * .23, .06, .10), (s * .23, .06, .06)], bev=.006, seg=1))
    add("crown_wings", merge(*wings), GO)
    # museau allongé (les têtes latérales, vues de côté, montrent un long museau)
    SN = ("muzzle", "nose", "jaw", "tongue", "fangs", "throat", "cheeks")
    for (n, bm, m, sm) in out:
        if n[len(pre):] in SN:
            for v in bm.verts:
                if v.co.y < -.05: v.co.y = -.05 + (v.co.y + .05) * SNOUT[0]
    return out

SNOUT = [1.0]

CROWN = ("crown_plate", "crown_gem", "crown_wings")
def build_head(pre, T, yaw, scale, parent, tilt=0.0, roll=0.0, snout=1.0, crown_turn=0.0):
    """Place une tête : bout du nez au point monde T, rotation yaw (°) autour de Z, museau allongé d'un facteur snout."""
    SNOUT[0] = snout
    R = (eul(0, 0, yaw) @ eul(tilt, roll, 0)).to_4x4()
    nose_l = Vector((0, -.05 - .25 * snout, -.045)) * scale
    Mx = Matrix.Translation(Vector(T) - (R @ nose_l.to_4d()).to_3d()) @ R @ Matrix.Scale(scale, 4)
    first = None
    Rc = Matrix.Translation((0, -.08, .12)) @ Matrix.Rotation(math.radians(crown_turn), 4, 'Z') @ Matrix.Translation((0, .08, -.12))
    for (n, bm, m, sm) in head_geo(pre):
        if crown_turn and n[len(pre):] in CROWN: xform(bm, Rc)
        xform(bm, Mx)
        par = parent if first is None else first
        make(n, bm, m, parent=par, smooth=sm)
        if first is None: first = n
    return Mx

HC = build_head("head_c_", P(310, 318, -1.10), -4.0, 1.0, "neck", tilt=-3, snout=1.3)
HR = build_head("head_r_", P(574, 380, -.98), 30.0, .95, "chest", tilt=-5, snout=1.4)
HL = build_head("head_l_", P(108, 372, -.78), -66.0, .95, "chest", tilt=-4, snout=1.45, crown_turn=28)

# oreilles dressées (pyramides à 4 pans), ancrées sur la capture
def ear(name, tip_px, base_px, y0, w, parent, depth=.16):
    tip = P(tip_px[0], tip_px[1], y0); b = P(base_px[0], base_px[1], y0 + .05)
    side = Vector((1, 0, 0)) * w / 2; dp = Vector((0, depth / 2, 0))
    make(name, hull([tip, b - side - dp, b + side - dp, b - side + dp, b + side + dp]), FD, parent=parent, smooth=False)
ear("ear_c_L", (265, 196), (275, 292), -.62, .24, "head_c_skull")
ear("ear_c_R", (441, 196), (412, 292), -.62, .24, "head_c_skull")
ear("ear_r", (575, 250), (560, 322), -.50, .17, "head_r_skull")
ear("ear_l", (198, 262), (205, 330), -.38, .15, "head_l_skull")

# ======================================================================= FOURRURE : gros blocs plats émoussés sur le dos, les épaules et les nuques
def slab(c, n, flow, w, l, th, lift):
    """Bloc de fourrure : plaque épaisse posée sur la surface, bord arrière relevé, sommet plat (émoussé)."""
    n = n.normalized(); f = (flow - n * flow.dot(n)).normalized(); s = n.cross(f)
    pts = []
    jit = lambda a: a * (1 + rng.uniform(-.15, .15))
    for (a, b) in ((-.5, -.5), (.5, -.5), (.55, .1), (.3, .5), (-.3, .5), (-.55, .1)):
        pts.append(c + s * jit(a * w) + f * jit(b * l) - n * th * .6)
    for (a, b) in ((-.42, -.5), (.42, -.5), (.45, .1), (.22, .45), (-.22, .45), (-.45, .1)):
        h = th + lift * (b + .5)
        pts.append(c + s * jit(a * w) + f * jit(b * l) + n * h)
    return hull(pts)

def surf_pt(center, radii, d):
    d = Vector(d).normalized()
    k = 1 / math.sqrt((d.x / radii[0]) ** 2 + (d.y / radii[1]) ** 2 + (d.z / radii[2]) ** 2)
    p = Vector(center) + d * k
    nrm = Vector(((p.x - center[0]) / radii[0] ** 2, (p.y - center[1]) / radii[1] ** 2, (p.z - center[2]) / radii[2] ** 2)).normalized()
    return p, nrm

fur_d, fur_m = [], []
BODY = ((0, .22, .93), (.74, .80, .58))
N = 200
for i in range(N):
    zz = 1 - (i + .5) / N * 1.4
    if zz < -0.35: continue
    r = math.sqrt(max(0, 1 - zz * zz)); a = i * 2.399963
    d = Vector((r * math.cos(a), r * math.sin(a), zz))
    p, nrm = surf_pt(*BODY, d)
    if p.y < -.35 and abs(p.x) < .45 and p.z < 1.35: continue   # devant le poitrail : sous les têtes
    flow = Vector((p.x * .4, 1, .3))
    w = rng.uniform(.20, .34); l = rng.uniform(.22, .36)
    flow = flow + Vector((rng.uniform(-.5, .5), 0, rng.uniform(-.3, .3)))
    bm = slab(p, nrm, flow, w, l, rng.uniform(.06, .10), rng.uniform(.06, .14))
    (fur_m if rng.random() < .2 else fur_d).append(bm)
# collerettes autour des trois nuques
for (Mx, sc_) in ((HC, 1.0), (HR, .9), (HL, .9)):
    for j in range(9):
        a = math.radians(-120 + j * 30)
        loc = (Mx @ Vector((.27 * math.sin(a), .16 + .05 * math.cos(a), .05 + .22 * math.cos(a)))).to_3d() if False else \
              Mx @ Vector((.25 * math.sin(a), .18, .02 + .24 * math.cos(a)))
        cen = Mx @ Vector((0, .1, -.05))
        nrm = (loc - cen).normalized()
        flow = (Mx.to_3x3() @ Vector((0, 1, 0))).normalized()
        bm = slab(loc, nrm, flow, .22 * sc_, .26 * sc_, .05, .10)
        (fur_m if rng.random() < .3 else fur_d).append(bm)
make("fur_blocks_dark", merge(*fur_d), FD, parent="body_core")
make("fur_blocks_mid", merge(*fur_m), FM, parent="body_core")

# ======================================================================= VEINES VERT NÉON (poitrail -> patte, sous la ceinture)
vein("fl_glow_L", "fl_leg_L", [(208, 532), (224, 555), (192, 585), (190, 609)], -.55, "glow_green")
vein("fl_glow_R", "fl_leg_R", [(523, 537), (510, 563)], -.55, "glow_green")
vein("fl_glow_R2", "fl_leg_R", [(497, 573), (527, 607), (513, 633)], -.55, "glow_green")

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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "cerbere_couronne.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 48
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W"); world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.84, 0.78, 1.0, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.9
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.25, 0.52, 0.72, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 30
chk.inputs["Color1"].default_value = (.10, .112, .17, 1); chk.inputs["Color2"].default_value = (.112, .126, .19, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.2; sun.color = (1.0, .97, .92); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(35), math.radians(0), math.radians(-30))
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

def shoot(name, cam_ob, res, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = transparent
    ground.is_shadow_catcher = transparent
    scene.camera = cam_ob; scene.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)

if "capture" in only:
    shoot("capture_alpha", cam_cap_ob, CAP["res"], transparent=True)
    shoot("capture", cam_cap_ob, CAP["res"])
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
