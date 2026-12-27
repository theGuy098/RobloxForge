"""Blender : construit le carreau (grille sculptée + pièces, recopiées autour pour le raccord) et le cuit vu de dessus."""
import math, sys
from pathlib import Path
import bpy, numpy as np
from mathutils import Matrix, Vector

nom = sys.argv[-1]
TMP = Path(__file__).resolve().parents[3] / ".claude" / "tmp_sols"
D = np.load(TMP / f"{nom}_relief.npz")
h, S, pieces = D["h"], float(D["S"]), D["pieces"]
rng = np.random.default_rng(int(D["graine"]) + 500)
G, MARGE = h.shape[0], 0.09  # marge recopiée : l'occlusion voit le voisin
N = 1024
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
scene = bpy.context.scene


def maillage(name, v, f, lisse=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(p) for p in v], [], f)
    if lisse:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    return me


def poser(me, matrice, couleur):
    o = bpy.data.objects.new(me.name, me)
    o.matrix_world = matrice
    o.color = couleur
    scene.collection.objects.link(o)


# Grille
b = int(G * MARGE)
H = np.pad(h, b, mode="wrap")
M = H.shape[0]
c = (np.arange(M) - b + 0.5) / G * S
X, Y = np.meshgrid(c, c)
me = bpy.data.meshes.new("grille")
co = np.stack([X, Y, H], -1).reshape(-1, 3).astype(np.float32)
i = np.arange(M * M).reshape(M, M)
q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4).astype(np.int32)
me.vertices.add(len(co)); me.vertices.foreach_set("co", co.ravel())
me.loops.add(q.size); me.loops.foreach_set("vertex_index", q.ravel())
me.polygons.add(len(q)); me.polygons.foreach_set("loop_start", np.arange(0, q.size, 4, dtype=np.int32))
me.polygons.foreach_set("use_smooth", np.ones(len(q), bool))
me.update(calc_edges=True)
poser(me, Matrix(), (0, 0, 0, 1))


# Formes
def caillou(name, plans, rude):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1)
    o = bpy.context.object
    me = o.data
    v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
    v *= (1, rng.uniform(0.68, 0.95), 1)
    for _ in range(plans):  # chaque plan taille une facette franche
        d = rng.standard_normal(3); d /= np.linalg.norm(d)
        dist = rng.uniform(0.62, 0.86)
        s = v @ d - dist * np.linalg.norm(np.array([1, .8, 1]) * d)
        v -= np.outer(np.clip(s, 0, None), d) * rude
    v += 0.02 * np.sin(v[:, [1, 2, 0]] * 5 + rng.random(3) * 6)
    me.vertices.foreach_set("co", v.ravel())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.name = name
    bpy.data.objects.remove(o)
    return me


def feuille(name):
    v, f, L, W = [], [], 12, 6
    large, courbe, pli, dent = rng.uniform(0.42, 0.6), rng.uniform(-0.25, 0.35), rng.uniform(0.15, 0.4), rng.uniform(0.0, 0.07)
    for a in range(L + 1):
        t = a / L
        w = large * math.sin(math.pi * t ** 0.8) ** 0.8 * (1 + dent * (a % 2 * 2 - 1)) + 0.012
        for k in range(W + 1):
            u = k / W * 2 - 1
            v.append((t * 2 - 1, u * w, pli * abs(u) * w + courbe * (t - 0.5) ** 2 * 2 - 0.04 * (k == W // 2)))
    for a in range(L):
        for k in range(W):
            p = a * (W + 1) + k
            f.append((p, p + 1, p + W + 2, p + W + 1))
    return maillage(name, v, f)


def tige(name, longueur, r, pas, onde):
    """Racine ou brindille : tube qui serpente et s'affine, moitié enterré en suivant le sol."""
    v, f, K = [], [], 10
    p, a, der = np.zeros(2), 0.0, 0.0
    n = max(6, int(longueur / pas))
    for i in range(n + 1):
        t = i / n
        der = 0.8 * der + onde * rng.standard_normal()
        a += der
        p = p + pas * np.array([math.cos(a), math.sin(a)])
        rr = r * (1 - 0.75 * t) * (1 + 0.12 * math.sin(i * 1.7) + 0.1 * rng.standard_normal())
        for k in range(K):
            g = k / K * 2 * math.pi
            e = rr * math.cos(g)
            v.append((p[0] - math.sin(a) * e, p[1] + math.cos(a) * e, rr * math.sin(g)))
    for i in range(n):
        for k in range(K):
            f.append((i * K + k, i * K + (k + 1) % K, (i + 1) * K + (k + 1) % K, (i + 1) * K + k))
    return v, f


def touffe(name):
    """Brins courts rabattus par les pas : lames effilées en étoile, peu dressées."""
    v, f = [], []
    for _ in range(11):
        a, l, w = rng.random() * 6.283, rng.uniform(0.55, 1.0), rng.uniform(0.045, 0.085)
        mont, tourne = rng.uniform(0.25, 0.75), rng.normal(0, 0.5)
        x0, y0, b0 = rng.normal(0, 0.16), rng.normal(0, 0.16), len(v)
        for i in range(6):
            s = i / 5
            aa = a + tourne * s
            px, py = x0 + l * s * math.cos(aa), y0 + l * s * math.sin(aa)
            z, e = mont * l * (s * 1.7 - 1.25 * s * s), w * (1 - s) ** 0.7 + 0.004
            for c in (-1, 0, 1):
                v.append((px - math.sin(aa) * e * c, py + math.cos(aa) * e * c, z - 0.35 * e * (c == 0)))
        for i in range(5):
            for c in range(2):
                q = b0 + i * 3 + c
                f.append((q, q + 1, q + 4, q + 3))
    return maillage(name, v, f)


def sol(x, y):
    return h[int(y / S * G) % G, int(x / S * G) % G]


pierres = [caillou(f"pierre{k}", 13, 1.0) for k in range(12)]
galets = [caillou(f"galet{k}", 5, 0.55) for k in range(10)]
feuilles = [feuille(f"feuille{k}") for k in range(8)]
touffes = [touffe(f"touffe{k}") for k in range(10)] if (pieces[:, 0] == 6).any() else []
for forme, x, y, z, r, aplati, ang, hasard in pieces:
    forme = int(forme)
    h2 = rng.random()
    masque = [1.0, 1.0, 0.0, 2.0, 3.0, 3.0, 3.0][forme]  # 1 pierre, 2 feuille, 3 bois ou brins
    couleur = (masque / 4, hasard, h2, 1)
    if forme in (4, 5):
        v, f = tige("t", aplati, r, max(0.05, r * 1.2), 0.10 if forme == 4 else 0.05)
        ca, sa, w = math.cos(ang), math.sin(ang), []
        for px, py, pz in v:
            gx, gy = x + ca * px - sa * py, y + sa * px + ca * py
            w.append((gx, gy, pz + sol(gx, gy) + (0.02 if forme == 4 else z - sol(x, y) + r)))
        if forme == 4:  # hauteur lissée : la racine ne copie pas chaque grain
            pass
        me = maillage("tige", w, f)
        lo, hi = np.min(w, 0), np.max(w, 0)
        for a in range(-1, 3):
            for e in range(-1, 3):
                dx, dy = (a - math.floor(x / S)) * S - 0, (e - math.floor(y / S)) * S
                for sx in (dx,):
                    if hi[0] + sx > -MARGE * S and lo[0] + sx < S * (1 + MARGE) and hi[1] + dy > -MARGE * S and lo[1] + dy < S * (1 + MARGE):
                        poser(me, Matrix.Translation((sx, dy, 0)), couleur)
        continue
    if forme in (3, 6):
        me = touffes[rng.integers(10)] if forme == 6 else feuilles[rng.integers(8)]
        incl = Matrix.Rotation(rng.normal(0, 0.16), 4, "X") @ Matrix.Rotation(rng.normal(0, 0.16), 4, "Y")
        ech = Matrix.Diagonal((r, r, r, 1))
    else:
        me = (galets if forme == 1 else pierres)[rng.integers(10)]
        incl = Matrix.Rotation(rng.normal(0, 0.18), 4, "X") @ Matrix.Rotation(rng.normal(0, 0.18), 4, "Y")
        ech = Matrix.Diagonal((r, r, r * aplati * rng.uniform(0.8, 1.2), 1))
    mat = Matrix.Rotation(ang, 4, "Z") @ incl @ ech
    for a in (-1, 0, 1):
        for e in (-1, 0, 1):
            px, py = x + a * S, y + e * S
            if -MARGE * S - r < px < S * (1 + MARGE) + r and -MARGE * S - r < py < S * (1 + MARGE) + r:
                poser(me, Matrix.Translation((px, py, z)) @ mat, couleur)

# Rendu orthographique : une passe d'émission par grandeur
cam = bpy.data.cameras.new("cam"); cam.type = "ORTHO"; cam.ortho_scale = S; cam.clip_end = 100
oc = bpy.data.objects.new("cam", cam); oc.location = (S / 2, S / 2, 20); scene.collection.objects.link(oc)
scene.camera = oc
r = scene.render
r.engine = "CYCLES"; scene.cycles.device = "CPU"
scene.cycles.use_denoising = False; scene.cycles.max_bounces = 0; scene.cycles.pixel_filter_type = "BOX"
r.resolution_x = r.resolution_y = N; r.resolution_percentage = 100
r.image_settings.file_format = "OPEN_EXR"; r.image_settings.color_depth = "32"; r.image_settings.color_mode = "RGB"
mat = bpy.data.materials.new("passe"); mat.use_nodes = True
nt = mat.node_tree
nt.nodes.clear()
sortie, emis = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeEmission")
nt.links.new(emis.outputs[0], sortie.inputs[0])
geo, info = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeObjectInfo")
ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 12
ao.inputs["Distance"].default_value = 0.055 * S if nom != "falaise" else 0.07 * S
bpy.context.view_layer.material_override = mat


def passe(source, spp):
    for l in list(emis.inputs[0].links):
        nt.links.remove(l)
    nt.links.new(source, emis.inputs[0])
    scene.cycles.samples = spp
    f = str(TMP / f"{nom}_passe.exr"); r.filepath = f
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(f, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    a = np.empty(N * N * 4, np.float32); im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(N, N, 4)[..., :3]


def seuil(valeur):
    m = nt.nodes.new("ShaderNodeMath"); m.operation = "COMPARE"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(info.outputs["Color"], sep.inputs[0]); nt.links.new(sep.outputs[0], m.inputs[0])
    m.inputs[1].default_value = valeur; m.inputs[2].default_value = 0.05
    return m.outputs[0]


normale = passe(geo.outputs["Normal"], 16)
haut = passe(geo.outputs["Position"], 16)[..., 2]
comb = nt.nodes.new("ShaderNodeCombineColor")
for k, v in enumerate((0.25, 0.5, 0.75)):
    nt.links.new(seuil(v), comb.inputs[k])
masques = passe(comb.outputs[0], 16)
teintes = passe(info.outputs["Color"], 16)
occ = passe(ao.outputs["AO"], 24)[..., 0]
np.savez(TMP / f"{nom}_cuit.npz", normale=normale, haut=haut, ao=occ, pierre=masques[..., 0], feuille=masques[..., 1], bois=masques[..., 2], h1=teintes[..., 1], h2=teintes[..., 2])
print("cuit", nom)
