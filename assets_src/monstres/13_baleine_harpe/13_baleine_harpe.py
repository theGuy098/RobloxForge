# Baleine harpe (13) — modélisation fidèle à reference.jpg, en bmesh.
# Usage : blender --background --python 13_baleine_harpe.py -- <dossier_fiche> <dossier_sortie> [vues séparées par des virgules]
#   vues : capture, face, profil, dessus, trois_quarts
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

argv = sys.argv[sys.argv.index("--") + 1:]
fiche_dir, out_dir = argv[0], argv[1]
only = argv[2].split(",") if len(argv) > 2 else ["capture", "face", "profil", "dessus", "trois_quarts"]
SAMPLES = int(os.environ.get("BH_SAMPLES", "48"))
os.makedirs(out_dir, exist_ok=True)
spec = json.load(open(os.path.join(fiche_dir, "spec.json"), encoding="utf-8"))

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
coll = bpy.data.collections.new("monster_13_baleine_harpe")
scene.collection.children.link(coll)

# ======================================================================= matériaux
def hex_rgba(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*[(x / 12.92) if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1)

M = {}
def newmat(id_, hexc, finish, emit=1.0):
    m = bpy.data.materials.new("mat_" + id_)
    b = m.node_tree.nodes["Principled BSDF"]; col = hex_rgba(hexc)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = {"matte": .7, "glossy": .3, "metal": .35, "emissive": .6}[finish]
    if finish == "metal": b.inputs["Metallic"].default_value = .25
    if finish == "emissive":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    M[id_] = m
for c in spec["palette"]:
    newmat(c["id"], {"harp_pink": "#DE7F73"}.get(c["id"], c["hex"]), c["finish"])
# couleurs lues sur la capture, absentes du spec
newmat("belly_dark", "#0A3646", "matte")      # gorge sombre
newmat("stripe_cyan", "#30C8BE", "emissive", .7)
newmat("pearl_blue", "#CFEFE6", "glossy")
newmat("eye_dark", "#06141F", "matte")
newmat("harp_pink_hi", "#F59A94", "matte")
newmat("pupil", "#02060A", "matte")
M["eye_turq"].node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = hex_rgba("#3FE0D0")
M["eye_turq"].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = .8

# ======================================================================= outils bmesh
def place(bm, loc, R=None):
    mat = Matrix.Translation(Vector(loc)) @ (R.to_4x4() if R is not None else Matrix.Identity(4))
    bmesh.ops.transform(bm, matrix=mat, verts=bm.verts)
    return bm

def chamfer(bm, off, seg=2):
    if off > 0:
        bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=off, offset_type='OFFSET',
                        segments=seg, profile=.5, affect='EDGES', clamp_overlap=True)

def hull(points, bev=0.0, seg=2):
    bm = bmesh.new()
    for p in points: bm.verts.new(Vector(p))
    res = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if junk: bmesh.ops.delete(bm, geom=junk, context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(2), verts=bm.verts[:], edges=bm.edges[:])
    chamfer(bm, bev, seg)
    return bm

def sphere(r, loc, seg=12, rings=8, R=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1)
    bmesh.ops.scale(bm, vec=Vector(r) if not isinstance(r, (int, float)) else Vector((r, r, r)), verts=bm.verts)
    return place(bm, loc, R)

def merge(*bms):
    out = bmesh.new(); me = bpy.data.meshes.new("_tmp")
    for b in bms:
        b.to_mesh(me); out.from_mesh(me); b.free()
    bpy.data.meshes.remove(me)
    return out

def sx(c, e):
    return math.copysign(abs(c) ** (2.0 / e), c)

class Loft:
    """Volume balayé : sections n-gonales (superellipse), rayons latéral rw, haut ru, bas rd, le long d'un chemin."""
    def __init__(self, secs, n=12, e=2.0, caps=True):
        # secs : liste de (centre, T, U_hint, rw, ru, rd)
        self.n, self.e = n, e
        self.frames = []
        bm = bmesh.new(); rings = []
        for (c, T, uh, rw, ru, rd) in secs:
            c = Vector(c); T = Vector(T).normalized(); uh = Vector(uh)
            S = T.cross(uh).normalized() if abs(T.dot(uh.normalized())) < .98 else T.cross(Vector((0, 1, 0))).normalized()
            U = S.cross(T).normalized()
            self.frames.append((c, S, U, rw, ru, rd))
            ring = []
            for j in range(n):
                a = 2 * math.pi * j / n
                x, z = sx(math.cos(a), e), sx(math.sin(a), e)
                ring.append(bm.verts.new(c + S * (rw * x) + U * (z * (ru if z >= 0 else rd))))
            rings.append(ring)
        for i in range(len(rings) - 1):
            for j in range(n):
                k = (j + 1) % n
                bm.faces.new((rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]))
        if caps:
            bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        self.bm = bm; self.nseg = len(rings) - 1

    def pt(self, ti, phi, lift=0.0):
        """point de surface : ti réel dans [0, nseg], phi (rad), décollé de `lift` suivant la normale approchée."""
        i = min(int(ti), len(self.frames) - 2); f = ti - i
        def at(k):
            c, S, U, rw, ru, rd = self.frames[k]
            x, z = sx(math.cos(phi), self.e), sx(math.sin(phi), self.e)
            return c + S * (rw * x) + U * (z * (ru if z >= 0 else rd)), c
        a, ca = at(i); b, cb = at(i + 1)
        p = a.lerp(b, f); cc = ca.lerp(cb, f)
        d = (p - cc)
        return p + (d.normalized() * lift if d.length > 1e-6 else Vector())

def smoothpath(pts, sub=4):
    out = []
    P = [Vector(p) for p in pts]; P = [P[0]] + P + [P[-1]]
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(sub):
            t = k / sub
            out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(P[-2])
    return out

def tube(path, wlist, tlist, normal, n=8, e=3.0, caps=True):
    """ruban/tube suivant `path` ; largeur dans le plan wlist, épaisseur tlist (suivant `normal`)."""
    secs = []
    N = len(path)
    for i, p in enumerate(path):
        T = (path[min(i + 1, N - 1)] - path[max(i - 1, 0)]).normalized()
        u = i / (N - 1)
        w = wlist(u) if callable(wlist) else wlist; t = tlist(u) if callable(tlist) else tlist
        secs.append((p, T, normal, w / 2, t / 2, t / 2))
    return Loft(secs, n=n, e=e, caps=caps)

# ======================================================================= création d'objets
OBJ, BVH = {}, {}
SMOOTH_ANGLE = math.radians(32)

def make(name, bm, mats, parent=None, smooth=True, mat_fn=None, sharp=None):
    if isinstance(bm, Loft): bm = bm.bm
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
        me.shade_smooth(); me.set_sharp_from_angle(angle=SMOOTH_ANGLE if sharp is None else math.radians(sharp))
    ob = bpy.data.objects.new(name, me); ob.location = center
    coll.objects.link(ob); OBJ[name] = (ob, parent)
    return ob

# ======================================================================= caméra de la capture
CAP = dict(res=(640, 950), fov=40, yaw=48.0, pitch=9.0, dist=12.5, target=(0.1, 0.0, 1.6), shift=(0.0, 0.075), roll=0.0)
def cap_setup():
    y, p = math.radians(CAP["yaw"]), math.radians(CAP["pitch"])
    fwd = Vector((-math.sin(y) * math.cos(p), math.cos(y) * math.cos(p), -math.sin(p)))
    CAP["loc"] = Vector(CAP["target"]) - fwd * CAP["dist"]
    cam = bpy.data.cameras.new("cam_capture"); cam.sensor_fit = "VERTICAL"; cam.angle_y = math.radians(CAP["fov"])
    cam.shift_x, cam.shift_y = CAP["shift"]
    co = bpy.data.objects.new("cam_capture", cam); scene.collection.objects.link(co)
    co.location = CAP["loc"]; co.rotation_euler = (math.radians(90 - CAP["pitch"]), 0, math.radians(CAP["yaw"]))
    scene.render.resolution_x, scene.render.resolution_y = CAP["res"]
    bpy.context.view_layer.update()
    CAP["obj"] = co; CAP["fwd"] = fwd
    fr = [co.matrix_world @ Vector((v.x, v.y, v.z)) - co.location for v in cam.view_frame(scene=scene)]
    CAP["frame"] = fr  # TR, BR, BL, TL (directions, z=-1)
cap_setup()

def px_dir(px, py):
    W, H = CAP["res"]; u, v = px / W, py / H
    tr, br, bl, tl = CAP["frame"]
    top = tl.lerp(tr, u); bot = bl.lerp(br, u)
    return top.lerp(bot, v).normalized()

def px_hit(target, px, py, lift=0.0):
    loc, nor, _, _ = BVH[target].ray_cast(CAP["loc"], px_dir(px, py))
    if loc is None:
        if px_hit.last is None: print("hors cible", target, px, py); return None, None
        L, N = px_hit.last                      # repli : plan de la dernière touche, normal à la caméra
        d = px_dir(px, py); t = (L - CAP["loc"]).dot(CAP["fwd"]) / d.dot(CAP["fwd"])
        return CAP["loc"] + d * t + N * lift, N
    px_hit.last = (loc, nor)
    return loc + nor * lift, nor
px_hit.last = None

def px_plane(px, py, depth):
    return CAP["loc"] + px_dir(px, py) * depth

def px_poly(name, target, polypx, mat, parent=None, th=.012, base=.003, smooth=False, bev=0.0):
    pts, ns = [], Vector()
    for (x, y) in polypx:
        p, n = px_hit(target, x, y)
        if p is None: continue
        pts.append(p); ns += n
    if len(pts) < 3: return
    n = ns.normalized()
    make(name, hull([p + n * base for p in pts] + [p + n * th for p in pts], bev=bev, seg=1), mat, parent=parent or target, smooth=smooth)

def strip(name, target, pts3, mat, w=.03, th=.014, parent=None, lift=.004):
    parts = []
    for a, b in zip(pts3, pts3[1:]):
        t = (b - a)
        if t.length < 1e-5: continue
        t.normalize()
        n = ((a + b) / 2 - Vector((0, a.y, 1.75))).normalized()
        s = n.cross(t).normalized(); n2 = t.cross(s).normalized()
        L = (b - a).length
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = Vector((v.co.x * w, v.co.y * th, v.co.z * (L + w * .6)))
        R = Matrix((s, n2, t)).transposed()
        parts.append(place(bm, (a + b) / 2, R))
    make(name, merge(*parts), mat, parent=parent or target, smooth=False)

# ======================================================================= CORPS (blanc dessus / gorge sombre dessous)
# sections : (y, zc, rw, ru, rd)
SEC = [(-2.18, 1.80, .10, .10, .10), (-2.08, 1.84, .42, .46, .40), (-1.85, 1.90, .68, .66, .76),
       (-1.45, 1.94, .84, .76, .96), (-0.95, 1.92, .88, .80, 1.02), (-0.40, 1.86, .80, .78, .94),
       (0.20, 1.78, .64, .66, .70), (0.80, 1.72, .42, .46, .44), (1.30, 1.70, .22, .26, .24), (1.55, 1.72, .08, .1, .1)]
def zc_at(y):
    for a, b in zip(SEC, SEC[1:]):
        if a[0] <= y <= b[0]:
            f = (y - a[0]) / (b[0] - a[0]); return a[1] + (b[1] - a[1]) * f
    return SEC[0][1]
body = Loft([(Vector((0, s[0], s[1])), Vector((0, 1, 0)), Vector((0, 0, 1)), s[2], s[3], s[4]) for s in SEC], n=24, e=2.2)
def body_mat(p, c):
    dz = c.z - zc_at(c.y)
    return 1 if dz < -0.14 else 0
make("body", body, ("white", "belly_dark"), mat_fn=body_mat, sharp=22)

# rayures de la gorge : lignes claires qui convergent vers le museau
for k in range(9):
    ph = math.radians(-8 - k * 9.5)
    pts = []
    for ti in [x * .25 for x in range(2, 24)]:
        yv = SEC[0][0] + ti * 0  # (indice -> y calculé par la loft)
        pts.append(body.pt(ti, ph + .07 * math.sin(ti * 1.9 + k * 1.3) + .02 * k * (ti / 6), .006))
    # on garde la partie avant (jusqu'au dos du ventre)
    pts = [p for p in pts if p.y < -0.25 - 0.04 * k]
    if len(pts) > 2:
        strip("stripe_%d" % k, "body", pts, "stripe_cyan", w=.014, th=.010)

# ======================================================================= TÊTE : plaques taillées (arcade, joue, lèvre) projetées depuis la caméra
# (les coordonnées sont des pixels de reference.jpg)
px_poly("brow_plate", "body", [(205, 472), (250, 455), (330, 455), (345, 472), (300, 488), (240, 492)], "white", th=.13, base=.02, bev=.02)
px_poly("brow_shadow", "body", [(250, 489), (300, 486), (338, 474), (330, 486), (290, 496), (255, 497)], "eye_dark", th=.03, base=.01)
px_poly("lip_plate", "body", [(240, 524), (300, 519), (326, 540), (268, 546)], "white", th=.04, base=.015, bev=.012)
px_poly("snout_bump", "body", [(114, 474), (150, 450), (205, 454), (228, 488), (190, 524), (126, 524)], "white", th=.09, base=.02, bev=.03)
px_poly("eye_socket", "body", [(252, 504), (270, 491), (294, 486), (316, 491), (322, 499), (306, 512), (284, 518), (264, 515)], "eye_dark", th=.025, base=.01, bev=.008)
px_poly("eye_iris", "body", [(259, 503), (273, 494), (292, 490), (310, 493), (309, 500), (297, 512), (282, 515), (267, 511)], "eye_turq", th=.04, base=.01, bev=.006)
px_poly("eye_pupil", "body", [(277, 496), (288, 494), (291, 503), (281, 508), (275, 503)], "pupil", th=.05, base=.01, bev=.004)
px_poly("eye_glint", "body", [(279, 497), (283, 496), (284, 501), (280, 501)], "pearl", th=.06, base=.01)
px_poly("eye_glint2", "body", [(288, 505), (292, 504), (293, 508), (289, 508)], "pearl", th=.06, base=.01)

# ======================================================================= QUEUE / lame blanche à bout turquoise
tail_path = smoothpath([(0.90, -0.55, 1.78), (1.20, -0.05, 1.52), (1.50, 0.50, 1.00), (1.72, 1.05, 0.40), (1.88, 1.60, 0.02)], 5)
def tw(u): return .84 * math.sin(math.pi * (.42 + .52 * u)) ** .7 * (1 - .5 * u ** 3) + .03
def tt(u): return .50 * math.sin(math.pi * (.42 + .52 * u)) ** .7 * (1 - .6 * u ** 3) + .03
tail = tube(tail_path, tw, tt, Vector((1, 0, 0)), n=6, e=2.6)
make("tail_blade", tail, ("white", "teal"), mat_fn=lambda p, c: 1 if min(p.index // 6, tail.nseg - 1) >= int(.58 * tail.nseg) else 0, sharp=20)

px_poly("jowl_white", "body", [(338, 522), (372, 516), (412, 556), (396, 606), (362, 592), (342, 560)], "white", th=.10, base=.02, bev=.02)
# ======================================================================= NAGEOIRES turquoise
fin_far = tube(smoothpath([(-0.85, -1.50, 1.55), (-0.95, -1.45, 1.20), (-0.95, -1.40, 0.82)], 4),
               lambda u: .50 * math.sin(math.pi * (.1 + .8 * u)) ** .6 + .02, lambda u: .10, Vector((1, 0, 0)), n=6, e=2.2)
make("pectoral_fin_far", fin_far, "teal", sharp=30)
fin_belly = tube(smoothpath([(0.45, -0.1, 1.15), (0.50, 0.05, 0.95), (0.55, 0.2, 0.85)], 3),
                 lambda u: .20 * (1 - u) + .02, lambda u: .05, Vector((1, 0, 0)), n=6, e=2.2)
make("belly_fin", fin_belly, "teal", sharp=30)

# ======================================================================= HARPES (cadre rose en lyre, 4 cordes dorées, nœud de base)
S_H = 410.0
def zp(zx, zy): return Vector(((zx - 480) / S_H, 0.0, (560 - zy) / 250.0))
NECK = [(480, 545), (540, 480), (610, 400), (700, 290), (790, 200), (860, 165), (930, 140), (990, 150), (1005, 178), (975, 198)]
BIG = [(860, 165), (950, 185), (1060, 225), (1160, 285), (1235, 355), (1245, 410), (1180, 475), (1060, 545), (900, 600), (740, 640), (640, 632)]
CROSS = [(480, 545), (560, 590), (645, 632)]
STR_LO = [(585, 525), (615, 548), (650, 580), (690, 603)]
STR_HI = [(870, 245), (955, 272), (1045, 308), (1075, 385)]

def harp(side, org, hy, tilt, scale=1.0, tag=""):
    """side=+1 : harpe côté +x ; plan = (A,B) ; a = vers l'extérieur, b = vers le haut."""
    A = Matrix.Rotation(math.radians(hy), 3, 'Z') @ Vector((side, 0, 0))
    B = Vector((side * math.sin(math.radians(tilt)), 0, math.cos(math.radians(tilt))))
    N = A.cross(B).normalized()
    def to3(zx, zy):
        q = zp(zx, zy) * scale
        return Vector(org) + A * q.x + B * q.z
    def ribbon(zpts, w0, w1, t, e=3.0, mid=0.0):
        path = smoothpath([to3(*p) for p in zpts], 4)
        return tube(path, lambda u: (w0 + (w1 - w0) * u + mid * math.sin(math.pi * u)) * scale, lambda u: t * scale, N, n=8, e=e)
    nm = "harp" + tag
    make(nm + "_neck", ribbon(NECK, .24, .12, .10), "harp_pink", sharp=36)
    make(nm + "_frame", ribbon(BIG, .16, .18, .10, mid=.30), "harp_pink", parent=nm + "_neck", sharp=36)
    make(nm + "_crossbar", ribbon(CROSS, .17, .17, .12, e=4), "harp_pink", parent=nm + "_neck", sharp=36)
    bs = []
    for lo, hi in zip(STR_LO, STR_HI):
        a, b = to3(*lo), to3(*hi)
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=.017 * scale, radius2=.017 * scale, depth=(b - a).length)
        z = (b - a).normalized(); x = N.cross(z).normalized(); y = z.cross(x)
        bs.append(place(bm, (a + b) / 2, Matrix((x, y, z)).transposed()))
    make(nm + "_strings", merge(*bs), "string_gold", parent=nm + "_neck", smooth=False)
    # nœud de base : œuf rose + collier doré
    base = to3(560, 600)
    make(nm + "_knob", sphere((.12 * scale, .12 * scale, .15 * scale), base + Vector((0, 0, .02)), seg=10, rings=7), "harp_pink", parent=nm + "_neck", sharp=40)
    make(nm + "_knob_gold", sphere((.14 * scale, .14 * scale, .07 * scale), base - Vector((0, 0, .09)), seg=10, rings=6), "gold", parent=nm + "_knob", sharp=40)





# ---- harpes calées pixel par pixel sur la capture (plan perpendiculaire à la caméra, volume épais)
def D2O(pts, ox=180, oy=250, k=1.03 / 3):   # coordonnées du zoom affiché -> pixels de reference.jpg
    return [(ox + x * k, oy + y * k) for (x, y) in pts]
PXM = lambda d: d * 2 * math.tan(math.radians(CAP["fov"]) / 2) / CAP["res"][1]
def lyre(tag, neck, big, cross, strings, depth, wn, wb, th, pk):
    N = -CAP["fwd"]
    def path3(pxpts, dz=0.0): return [px_plane(x, y, depth + dz) for (x, y) in pxpts]
    def rib(pxpts, w0, w1, wmid, t, pk=1.0):
        path = smoothpath(path3(pxpts), 4)
        wf = lambda u: (w0 + (w1 - w0) * u + wmid * math.sin(math.pi * u ** pk)) * PXM(depth)
        return tube(path, wf, lambda u: t * (.55 + .45 * math.sin(math.pi * min(1, max(0, u))) ** .5), N, n=10, e=2.4)
    make("harp" + tag + "_neck", rib(D2O(neck), wn[0], wn[1], wn[2], th), "harp_pink", sharp=50)
    make("harp" + tag + "_frame", rib(D2O(big), wb[0], wb[1], wb[2], th, pk), "harp_pink", parent="harp" + tag + "_neck", sharp=50)
    make("harp" + tag + "_crossbar", rib(D2O(cross), 12, 12, 4, th * 1.2), "harp_pink", parent="harp" + tag + "_neck", sharp=50)
    # liseré clair sur le bord extérieur (haut de la grande branche)
    bp = D2O(big); path = smoothpath(path3(bp, -0.03), 4)
    make("harp" + tag + "_rim", tube(path, lambda u: 5 * PXM(depth) * (1 - .5 * u), lambda u: th * .5, N, n=6, e=2.4), "harp_pink_hi", parent="harp" + tag + "_neck", sharp=50)
    bs = []
    for lo, hi in strings:
        a = px_plane(*D2O([lo])[0], depth); b = px_plane(*D2O([hi])[0], depth)
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=4.0 * PXM(depth), radius2=4.0 * PXM(depth), depth=(b - a).length)
        z = (b - a).normalized(); x = N.cross(z).normalized(); y = z.cross(x)
        bs.append(place(bm, (a + b) / 2, Matrix((x, y, z)).transposed()))
    make("harp" + tag + "_strings", merge(*bs), "string_gold", parent="harp" + tag + "_neck", smooth=False)

R_NECK = [(480, 545), (540, 480), (610, 400), (700, 290), (790, 200), (860, 165), (930, 140), (990, 150), (1005, 178), (975, 198)]
R_BIG = [(860, 165), (950, 185), (1060, 225), (1160, 285), (1235, 355), (1245, 410), (1180, 475), (1060, 545), (900, 600), (740, 640), (640, 632)]
R_CROSS = [(480, 545), (560, 590), (645, 632)]
R_STR = [((585, 525), (870, 245)), ((615, 548), (955, 272)), ((650, 580), (1045, 308)), ((690, 603), (1075, 385))]
lyre("_R", R_NECK, R_BIG, R_CROSS, R_STR, CAP["dist"] - 0.6, (26, 14, 8), (14, 16, 30), .15, 1.6)
L_NECK = [(300, 520), (330, 440), (380, 330), (440, 220), (500, 130), (528, 92), (508, 66), (470, 66), (455, 90)]
L_BIG = [(130, 590), (60, 480), (40, 400), (80, 320), (160, 230), (270, 170), (380, 130), (450, 100), (500, 70)]
L_CROSS = [(130, 590), (215, 560), (300, 520)]
L_STR = [((190, 450), (210, 330)), ((230, 490), (298, 235)), ((285, 470), (383, 200)), ((340, 430), (458, 172))]
lyre("_L", L_NECK, L_BIG, L_CROSS, L_STR, CAP["dist"] - 0.1, (22, 14, 8), (14, 14, 24), .14, 0.6)
# nœuds de base : œuf rose + collier doré
for tg, (kx, ky), dd in (("_R", (376, 470), .6), ("_L", (257, 441), .1)):
    c = px_plane(kx, ky, CAP["dist"] - dd); rpx = PXM(CAP["dist"] - dd)
    make("harp" + tg + "_knob", sphere((11 * rpx, 11 * rpx, 15 * rpx), c, seg=10, rings=7), "harp_pink", parent="harp" + tg + "_neck", sharp=45)
    make("harp" + tg + "_knob_gold", sphere((13 * rpx, 13 * rpx, 7 * rpx), c + Vector((0, 0, -17 * rpx)), seg=10, rings=6), "gold", parent="harp" + tg + "_knob", sharp=45)

# ======================================================================= CROCHET doré + PERLE
HD = CAP["dist"] - 1.9
hk_px = [(168, 568), (172, 610), (192, 652), (225, 668), (262, 646), (290, 614), (304, 586)]
hk_pts = [px_plane(x, y, HD) for (x, y) in hk_px]
def hk_r(u): return .078 * (1 - .55 * abs(2 * u - 1) ** 2)
hook = tube(smoothpath(hk_pts, 5), lambda u: 2 * hk_r(u), lambda u: 2 * hk_r(u), Vector((0, 0, 1)), n=6, e=2.0)
make("hook_arc", hook, "gold", sharp=40)
pc = px_plane(207, 633, HD + .05)
pr = 33 * (pc - CAP["loc"]).length * 2 * math.tan(math.radians(CAP["fov"]) / 2) / CAP["res"][1]
make("pearl", sphere(pr, pc, seg=14, rings=10), "pearl_blue", parent="hook_arc", sharp=60)

from bpy_extras.object_utils import world_to_camera_view
def proj(p):
    c = world_to_camera_view(scene, CAP["obj"], Vector(p)); return (round(c.x * CAP["res"][0]), round((1 - c.y) * CAP["res"][1]))
for nm in ("harp_R_knob", "harp_L_knob", "tail_blade", "body"):
    if nm in OBJ: print("px", nm, proj(OBJ[nm][0].matrix_world.translation))
print("px nez", proj((0, -2.18, 1.8)), "queue-tip", proj((1.5, 1.35, .35)))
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
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, "baleine_harpe.blend"))

# ======================================================================= rendus
corners = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
lo = Vector([min(c[i] for c in corners) for i in range(3)]); hi = Vector([max(c[i] for c in corners) for i in range(3)])
center = (lo + hi) / 2; size = max(hi - lo)
print("dims:", [round(x, 2) for x in (hi - lo)])
scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = True
scene.view_settings.view_transform = "Standard"
world = bpy.data.worlds.new("W")
world.node_tree.nodes["Background"].inputs[0].default_value = (0.60, 0.56, 0.78, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.95
wn = world.node_tree.nodes; wl = world.node_tree.links
sky = wn.new("ShaderNodeTexGradient"); 
skyc = wn.new("ShaderNodeBackground"); skyc.inputs[0].default_value = (0.20, 0.45, 0.70, 1)
lp = wn.new("ShaderNodeLightPath"); mix = wn.new("ShaderNodeMixShader")
wl.new(lp.outputs["Is Camera Ray"], mix.inputs[0]); wl.new(wn["Background"].outputs[0], mix.inputs[1])
wl.new(skyc.outputs[0], mix.inputs[2]); wl.new(mix.outputs[0], wn["World Output"].inputs[0])
wn.remove(sky)
scene.world = world
gm = bpy.data.meshes.new("ground"); gb = bmesh.new()
bmesh.ops.create_grid(gb, x_segments=1, y_segments=1, size=60); gb.to_mesh(gm); gb.free()
gmat = bpy.data.materials.new("ground")
gp = gmat.node_tree.nodes["Principled BSDF"]
chk = gmat.node_tree.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 22
chk.inputs["Color1"].default_value = (.13, .19, .27, 1); chk.inputs["Color2"].default_value = (.16, .22, .31, 1)
gmat.node_tree.links.new(chk.outputs["Color"], gp.inputs["Base Color"]); gp.inputs["Roughness"].default_value = .9
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); ground.location.z = -0.8; scene.collection.objects.link(ground)
sun = bpy.data.lights.new("sun", "SUN"); sun.energy = 1.7; sun.color = (1.0, .96, .96); sun.angle = math.radians(6)
so = bpy.data.objects.new("sun", sun); so.rotation_euler = (math.radians(55), math.radians(0), math.radians(25))
scene.collection.objects.link(so)
tgt = bpy.data.objects.new("target", None); tgt.location = center; scene.collection.objects.link(tgt)

def shoot(name, cam_ob, res, transparent=False):
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.film_transparent = transparent
    ground.is_shadow_catcher = transparent
    scene.camera = cam_ob; scene.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)

if "capture" in only:
    shoot("capture_alpha", CAP["obj"], CAP["res"], transparent=True)
    shoot("capture", CAP["obj"], CAP["res"])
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
