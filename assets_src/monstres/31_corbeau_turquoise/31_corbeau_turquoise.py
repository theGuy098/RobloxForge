# Corbeau turquoise (31) - modélisation bmesh fidèle à reference.jpg
# Usage : blender --background --python 31_corbeau_turquoise.py -- <dossier_fiche> <dossier_sortie> [vues]
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix, Euler

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_31_corbeau_turquoise")
scene.collection.children.link(coll)

# ---------------------------------------------------------------- matériaux
def hex_rgb(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]

def mk_mat(name, hx, finish="matte"):
    m = bpy.data.materials.new(name)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*hex_rgb(hx), 1)
    b.inputs["Roughness"].default_value = {"matte": .85, "glossy": .5}.get(finish, .85)
    return m

M = {c["id"]: mk_mat("mat_" + c["id"], c["hex"], c["finish"]) for c in spec["palette"]}
PAL = {c["id"]: c["hex"] for c in spec["palette"]}
_cache = {}
def grad_mat(hx):
    """Teinte intermédiaire (dégradé de la capture) quantifiée, matériau partagé."""
    if hx not in _cache:
        _cache[hx] = mk_mat("mat_grad_" + hx.lstrip("#"), hx)
    return _cache[hx]

def lerp_hex(a, b, t):
    A = [int(a[i:i + 2], 16) for i in (1, 3, 5)]; B = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    t = max(0, min(1, t)); t = round(t * 5) / 5      # 6 paliers
    return "#%02x%02x%02x" % tuple(int(A[i] + (B[i] - A[i]) * t) for i in range(3))

def ramp(stops, t):
    for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
        if t <= t1:
            return lerp_hex(c0, c1, (t - t0) / (t1 - t0))
    return stops[-1][1]

# ---------------------------------------------------------------- outils bmesh (coordonnées monde)
def place(bm, loc=(0, 0, 0), R=None):
    mat = Matrix.Translation(Vector(loc)) @ (R.to_4x4() if R is not None else Matrix.Identity(4))
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts)
    return bm

def eul(rx=0, ry=0, rz=0):
    return Euler((math.radians(rx), math.radians(ry), math.radians(rz))).to_matrix()

def ico(r, loc, sub=2, R=None, jitter=0.0):
    """Icosphère facettée déformée (r = demi-axes)."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    for i, v in enumerate(bm.verts):
        k = 1 + jitter * math.sin(i * 12.9898) * 1.0
        v.co = Vector((v.co.x * r[0] * k, v.co.y * r[1] * k, v.co.z * r[2] * k))
    return place(bm, loc, R)

def hull(points):
    bm = bmesh.new()
    for p in points: bm.verts.new(Vector(p))
    res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    junk = [g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)]
    junk = list(set(junk))
    if junk: bmesh.ops.delete(bm, geom=junk, context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(2), verts=bm.verts[:], edges=bm.edges[:])
    return bm

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def frame(a, b, up=Vector((0, 0, 1))):
    z = (Vector(b) - Vector(a)).normalized()
    if abs(z.dot(up)) > .95: up = Vector((0, 1, 0))
    x = up.cross(z).normalized(); y = z.cross(x)
    return Matrix((x, y, z)).transposed()

def cone(a, b, r, n=5, r2=0.0):
    """Cône/tronc à n côtés de a (base) vers b (pointe)."""
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r[0] if isinstance(r, tuple) else r,
                          radius2=r2, depth=L)
    if isinstance(r, tuple):
        for v in bm.verts:
            v.co.y *= r[1] / r[0]
    bmesh.ops.translate(bm, vec=(0, 0, L / 2), verts=bm.verts)
    return place(bm, a, frame(a, b))

def tube(a, b, ra, rb, n=6):
    a, b = Vector(a), Vector(b); L = (b - a).length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=ra, radius2=rb, depth=L)
    bmesh.ops.translate(bm, vec=(0, 0, L / 2), verts=bm.verts)
    return place(bm, a, frame(a, b))

OBJ = {}
def make(name, bm, mats, parent=None, mat_fn=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    center = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    bmesh.ops.translate(bm, vec=-center, verts=bm.verts)
    me = bpy.data.meshes.new(name); 
    ids = list(mats) if isinstance(mats, (tuple, list)) else [mats]
    mlist = []
    def idx_of(m):
        if m not in mlist: mlist.append(m)
        return mlist.index(m)
    for i in ids: idx_of(M[i])
    bm.to_mesh(me); bm.free()
    for p in me.polygons:
        if mat_fn:
            c = p.center + center
            r = mat_fn(c, p)
            m = M[r] if r in M else grad_mat(r)
            p.material_index = idx_of(m)
        else:
            p.material_index = 0
    for m in mlist: me.materials.append(m)
    me.shade_flat()
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ================================================================= GÉOMÉTRIE (monde, regarde vers -Y)
TEAL, DEEP, MINT, LIME = PAL["body_teal"], PAL["body_deep"], PAL["mint"], PAL["belly_lime"]

# --- corps central : ovoïde dressé, plus clair vers l'avant/haut
def body_col(c, p):
    t = (c.y + 0.35) / 0.9      # 0 avant -> 1 arrière
    return ramp([(0, "#3fd6cf"), (1, "#1a9b95")], t)
make("body_core", ico((0.3, 0.4, 0.4), (0, 0.06, 0.56), 2, jitter=0.05), "body_teal", mat_fn=body_col)

# --- poitrail menthe qui avance, ventre vert-jaune
def chest_col(c, p):
    return ramp([(0.0, "#bff2e0"), (0.5, "#d4f8e4"), (1, "#cdf0a8")], (1.0 - c.z) / 0.55)
make("chest", ico((0.25, 0.22, 0.34), (0, -0.2, 0.72), 2, jitter=0.04), "mint", parent="body_core", mat_fn=chest_col)
make("belly", ico((0.27, 0.27, 0.18), (0, 0.0, 0.36), 2, jitter=0.04), "belly_lime", parent="body_core")

# --- écailles de poitrail (plumes triangulaires pointe en bas, plaquées sur le poitrail)
def chest_y(x, z):
    q = 1 - (x / 0.25) ** 2 - ((z - 0.72) / 0.34) ** 2
    return -0.2 - 0.22 * math.sqrt(max(q, 0.0)) - 0.004
def sc_col(c, p):
    return ramp([(0, "#dcfaee"), (0.5, "#d8f8d0"), (1, "#cdf09a")], (0.95 - c.z) / 0.55)
def scale_row(z, w, h, xs, th=0.025):
    parts = []
    for x in xs:
        pts = []
        for (px, pz) in ((x - w / 2, z + h / 2), (x + w / 2, z + h / 2), (x, z - h / 2)):
            yy = chest_y(px, pz)
            pts += [(px, yy, pz), (px, yy - th, pz)]
        parts.append(hull(pts))
    return merge(*parts)
make("chest_scale_1", scale_row(0.86, 0.2, 0.17, (-0.1, 0.1)), "mint", parent="chest", mat_fn=sc_col)
make("chest_scale_2", scale_row(0.64, 0.19, 0.2, (-0.12, 0.06, 0.2)), "mint", parent="chest", mat_fn=sc_col)
make("chest_scale_3", scale_row(0.43, 0.18, 0.14, (0.0,)), "belly_lime", parent="belly", mat_fn=sc_col)

# --- cou + tête
make("neck", ico((0.25, 0.24, 0.22), (0, -0.16, 0.96), 2), "body_teal", mat_fn=lambda c, p: ramp([(0, "#41dcd5"), (1, "#27c3c1")], (1.1 - c.z) / 0.3))
def head_col(c, p):
    return ramp([(0, "#8af7e0"), (0.5, "#4ee9dc"), (1, "#27c5c8")], (1.36 - c.z) / 0.5)
make("head", ico((0.26, 0.28, 0.22), (0, -0.28, 1.14), 2, jitter=0.04), "body_teal", parent="neck", mat_fn=head_col)
make("cap_top", hull([(-0.06, -0.33, 1.33), (0.06, -0.33, 1.33), (-0.07, -0.15, 1.33), (0.07, -0.15, 1.33),
                      (-0.045, -0.31, 1.39), (0.045, -0.31, 1.39), (-0.05, -0.19, 1.39), (0.05, -0.19, 1.39)]), "cap_white", parent="head")

# --- bec : pyramide effilée jaune (dégradé menthe -> jaune), mandibule dessous
bk0, bk1 = Vector((0, -0.42, 1.12)), Vector((0, -0.88, 1.04))
def beak_col(c, p):
    return ramp([(0, "#c4f0a8"), (0.45, "#e6ee6a"), (1, "#f1e03f")], (-0.45 - c.y) / 0.4)
make("beak_upper", cone(bk0, bk1, (0.15, 0.105), 4), "beak_yellow", parent="head", mat_fn=beak_col)
make("beak_lower", cone(Vector((0, -0.44, 1.07)), Vector((0, -0.7, 1.01)), (0.08, 0.035), 4), "beak_deep", parent="head")
# --- yeux fermés : fente courbe en sourire, de chaque côté de la tête
def eye(s):
    def ex(y, z):
        q = 1 - ((y + 0.28) / 0.28) ** 2 - ((z - 1.14) / 0.22) ** 2
        return 0.26 * math.sqrt(max(q, 0.02))
    seg = [(-0.50, 1.165), (-0.43, 1.135), (-0.36, 1.12), (-0.29, 1.125), (-0.245, 1.15)]
    parts = []
    for (y, z), (y2, z2) in zip(seg, seg[1:]):
        parts.append(hull([(s * (ex(y, z) - 0.004), y, z + 0.012), (s * (ex(y, z) + 0.004), y, z - 0.012),
                           (s * (ex(y2, z2) - 0.004), y2, z2 + 0.012), (s * (ex(y2, z2) + 0.004), y2, z2 - 0.012)]))
    return merge(*parts)
make("eye.R", eye(1), "ink", parent="head")
make("eye.L", eye(-1), "ink", parent="head")

# --- grande aile (côté +X) : dôme + plumes étagées, pointes vers le bas
def wing_col(c, p):
    t = (1.62 - c.z) / 1.3
    return ramp([(0, "#1d8fa0"), (0.15, "#2b9a82"), (0.32, "#6f8c3a"), (0.5, "#6a7430"), (0.75, "#4b5f2a"), (1, "#3b5328")], t)
def wfeather(pts_yz, x0, x1, bulge=0.04):
    pts = []
    cy = sum(p[0] for p in pts_yz) / len(pts_yz); cz = sum(p[1] for p in pts_yz) / len(pts_yz)
    for (y, z) in pts_yz:
        pts += [(x0, y, z), (x1, y, z)]
    pts += [(x1 + bulge, cy, cz), (x0 - 0.0, cy, cz)]
    return hull(pts)
def leaf(cy, ztop, ztip, w, x0, x1, bulge=0.1, shoulder=0.35, side=1):
    """Grande plume facettée (pointe vers le bas), épaisse, bombée côté +X."""
    zs = ztop - (ztop - ztip) * shoulder
    pts_yz = [(cy - w * 0.28, ztop + 0.02), (cy + w * 0.28, ztop + 0.0), (cy + w * 0.5, ztop - 0.12), (cy + w * 0.52, zs),
              (cy + w * 0.12, ztip + 0.12), (cy + w * 0.0, ztip), (cy - w * 0.18, ztip + 0.14), (cy - w * 0.5, zs + 0.02), (cy - w * 0.5, ztop - 0.12)]
    pts = []
    for (y, z) in pts_yz:
        pts += [(x0, y, z), (x1 - 0.04 * abs(y - cy) / w * 2, y, z)]
    zc = (ztop + ztip) / 2 + 0.05
    pts += [(x1 + bulge, cy - w * 0.08, zc + 0.08), (x1 + bulge * 0.7, cy + w * 0.2, zc - 0.1), (x1 + bulge * 0.5, cy, ztop - 0.1)]
    pts.append(((x0 + x1) / 2 + bulge * 0.5, cy + w * 0.05, ztop + 0.0))
    pts = [(side * q[0], q[1], q[2]) for q in pts]
    return hull(pts)
def wcol_top(c, p):   # dôme bleu-vert
    return ramp([(0, "#1a5a90"), (0.3, "#1f7886"), (0.65, "#33804e"), (1, "#5a822c")], (1.55 - c.z) / 0.8)
def wcol_a(c, p):     # plume avant olive-jaune
    return ramp([(0, "#8a9a30"), (0.4, "#9a8a22"), (1, "#8a6c1a")], (1.2 - c.z) / 0.45)
def wcol_b(c, p):
    return ramp([(0, "#6a8a2c"), (1, "#7a7a22")], (0.95 - c.z) / 0.5)
def wcol_c(c, p):
    return ramp([(0, "#4a8a34"), (1, "#2f6a40")], (0.65 - c.z) / 0.45)
make("wing_big", leaf(0.0, 1.5, 0.6, 0.92, 0.16, 0.42, 0.1, 0.3), "wing_green", parent="body_core", mat_fn=wcol_top)
make("wing_big_lower", leaf(0.12, 1.0, 0.36, 0.66, 0.16, 0.4, 0.09), "wing_olive", parent="body_core", mat_fn=wcol_b)
make("wing_tip", leaf(0.18, 0.7, 0.14, 0.54, 0.16, 0.42, 0.07), "wing_olive", parent="wing_big_lower", mat_fn=wcol_c)
make("wing_feather_1", leaf(-0.1, 1.2, 0.5, 0.72, 0.24, 0.46, 0.1), "wing_olive", parent="wing_big", mat_fn=wcol_a)
make("wing_feather_2", leaf(0.3, 1.25, 0.55, 0.4, 0.1, 0.34, 0.08), "wing_green", parent="wing_big", mat_fn=wcol_top)
make("wing_feather_3", leaf(0.38, 0.9, 0.45, 0.32, 0.08, 0.3, 0.06), "wing_olive", parent="wing_big", mat_fn=wcol_b)
make("wing_feather_4", leaf(0.42, 0.62, 0.32, 0.26, 0.08, 0.28, 0.05), "wing_dark", parent="wing_big", mat_fn=wcol_c)
# --- petite aile (côté -X), vert sombre, visible à gauche du corps
def swing_col(c, p):
    return ramp([(0, "#2c8068"), (1, "#1c4a3a")], (1.0 - c.z) / 0.6)
make("wing_small", leaf(-0.02, 1.02, 0.28, 0.5, 0.2, 0.36, 0.06, 0.4, side=-1), "wing_green", parent="body_core", mat_fn=swing_col)
make("wing_small_tip", leaf(0.02, 0.6, 0.18, 0.3, 0.18, 0.3, 0.04, 0.4, side=-1), "wing_dark", parent="wing_small")
# --- queue
make("tail_main", hull([(-0.16, 0.4, 0.45), (0.16, 0.4, 0.45), (-0.18, 0.7, 0.5), (0.18, 0.7, 0.5), (-0.1, 0.8, 0.7), (0.1, 0.8, 0.7), (0, 0.9, 0.82)]),
     "tail_green", parent="body_core")
make("tail_feather_1", hull([(0.16, 0.55, 0.35), (0.28, 0.6, 0.5), (0.1, 0.95, 0.7), (0.12, 0.6, 0.3)]), "tail_green", parent="tail_main")
make("tail_feather_2", hull([(-0.16, 0.55, 0.35), (-0.28, 0.6, 0.5), (-0.1, 0.95, 0.7), (-0.12, 0.6, 0.3)]), "wing_dark", parent="tail_main")
make("back_scale", hull([(-0.1, 0.2, 1.0), (0.1, 0.2, 1.0), (-0.1, 0.34, 1.1), (0.1, 0.34, 1.1), (0, 0.48, 0.95)]), "body_deep", parent="body_core")

# --- pattes et pieds : pattes courtes turquoise, pieds trapus dégradé turquoise -> lime
def leg_col(c, p):
    return ramp([(0, "#1d9c98"), (1, "#3ccdc9")], (0.5 - c.z) / 0.4)
for s, nm, lx, ly in ((1, "R", 0.2, 0.12), (-1, "L", -0.2, -0.02)):
    make("leg." + nm, tube((lx, ly, 0.38), (lx, ly - 0.04, 0.1), 0.12, 0.09, 6), "body_teal", parent="body_core", mat_fn=leg_col)
    def fcol(c, p, ly=ly):
        t = (c.y - ly) / -0.34
        return ramp([(0, "#2fc6c2"), (0.45, "#4fd2b8"), (0.8, "#b4e866"), (1, "#c8ea5a")], t)
    foot = hull([(lx - 0.11, ly + 0.08, 0.0), (lx + 0.11, ly + 0.08, 0.0), (lx - 0.1, ly - 0.14, 0.0), (lx + 0.1, ly - 0.14, 0.0),
                 (lx - 0.08, ly + 0.07, 0.1), (lx + 0.08, ly + 0.07, 0.1), (lx - 0.06, ly - 0.1, 0.07), (lx + 0.06, ly - 0.1, 0.07)])
    make("foot." + nm, foot, "leg_yellow", parent="leg." + nm, mat_fn=fcol)
    toes = []
    for ang, L in ((0, 0.26), (30, 0.2), (-30, 0.2)):
        a = math.radians(ang)
        base = Vector((lx + math.sin(a) * 0.03, ly - 0.08, 0.06)); tip = Vector((lx + math.sin(a) * L, ly - 0.08 - math.cos(a) * L, 0.03))
        toes.append(tube(base, tip, 0.09, 0.06, 5))
    make("toes." + nm, merge(*toes), "leg_yellow", parent="foot." + nm, mat_fn=fcol)

# ================================================================= parentage
bpy.context.view_layer.update()
for name, (ob, par) in OBJ.items():
    if par:
        p = OBJ[par][0]; ob.parent = p; ob.matrix_parent_inverse = p.matrix_world.inverted()
bpy.context.view_layer.update()
meshes = [o for o in coll.objects if o.type == "MESH"]
tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
zmin = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
print("objets:", len(meshes), "triangles:", tris, "zmin:", round(zmin, 4))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "corbeau_turquoise.blend"))

# ================================================================= caméra de la capture
CAP = dict(res=(640, 950), fov=40, dist=3.4, az=22.0, pitch=12.7, tz=0.72, shift=(0.0, 0.0))
az, pt = math.radians(CAP["az"]), math.radians(CAP["pitch"])
look = Vector((-math.sin(az) * math.cos(pt), math.cos(az) * math.cos(pt), -math.sin(pt)))
CAP["loc"] = Vector((0, 0, CAP["tz"])) - look * CAP["dist"]

corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = 40
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
wn = world.node_tree.nodes; wl = world.node_tree.links
wn["Background"].inputs[0].default_value = (0.75, 0.82, 0.9, 1); wn["Background"].inputs[1].default_value = 1.45
sky = wn.new("ShaderNodeBackground"); sky.inputs[0].default_value = (0.40, 0.65, 0.85, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(sky.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=1500); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground"); gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 3600
chk.inputs["Color1"].default_value = (.105, .115, .20, 1); chk.inputs["Color2"].default_value = (.125, .135, .225, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 2.6; sun.color = (1.0, .97, .92); sun.angle = math.radians(8)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(50), math.radians(0), math.radians(120))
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
    co.location = CAP["loc"]
    co.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, az)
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
