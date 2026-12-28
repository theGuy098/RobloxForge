"""Version lointaine d'un bâtiment géant : enveloppe extérieure de 60 000 triangles au plus, couleurs dans une texture par pièce.

sh tools/blender/file4.sh art/blender/batiments/enveloppe_loin.py -- <tour_guilde|bibliotheque|cathedrale> [--pas 5] [--tri 56000] [--px 1400]

Le bâtiment complet est photographié de tout autour (profondeur et couleur). Les profondeurs creusent un volume de petits cubes : ce que
personne ne voit du dehors reste plein. La surface du volume est simplifiée, dépliée, puis chaque point reprend la couleur des photos."""
import argparse
import math
import os
import pickle
import sys
import tempfile

import bpy
import numpy as np
from mathutils import Matrix, Vector

RACINE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
ap = argparse.ArgumentParser()
ap.add_argument("nom")
ap.add_argument("--pas", type=float, default=5)
ap.add_argument("--tri", type=int, default=56000)
ap.add_argument("--px", type=int, default=1400)
ap.add_argument("--texture", type=int, default=1024)
ap.add_argument("--fermer", type=int, default=0, help="bouche les creux plus étroits que 2 x ce nombre de cubes")
ap.add_argument("--photos", help="fichier où garder les photos, pour refaire la suite sans les reprendre")
o = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
DOSSIER = os.path.join(RACINE, "art", "export", "batiments", o.nom)
bpy.ops.wm.open_mainfile(filepath=os.path.join(DOSSIER, o.nom + ".blend"))
sc = bpy.context.scene
SOL = -4.0                                                       # sol provisoire, retiré à la fin


def bornes():
    lo, hi = np.full(3, 1e9), np.full(3, -1e9)
    for ob in sc.objects:
        if ob.type == "MESH":
            b = np.array([ob.matrix_world @ Vector(c) for c in ob.bound_box])
            lo, hi = np.minimum(lo, b.min(0)), np.maximum(hi, b.max(0))
    return lo, hi


def couleur_seule():
    """Chaque matière n'émet plus que sa couleur, un peu assombrie dans les creux ; le verre laisse deviner ce qu'il y a derrière."""
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        n, l = m.node_tree.nodes, m.node_tree.links
        p = next((x for x in n if x.type == "BSDF_PRINCIPLED"), None)
        s = next((x for x in n if x.type == "OUTPUT_MATERIAL"), None)
        if not p or not s:
            print("matière laissée telle quelle :", m.name)
            continue
        em, ao, mul = n.new("ShaderNodeEmission"), n.new("ShaderNodeAmbientOcclusion"), n.new("ShaderNodeMath")
        ao.samples, ao.inputs["Distance"].default_value = 4, 30
        mul.operation, mul.inputs[1].default_value, mul.inputs[2].default_value = "MULTIPLY_ADD", 0.5, 0.5
        l.new(ao.outputs["AO"], mul.inputs[0])
        l.new(mul.outputs[0], em.inputs["Strength"])
        source, val = p.inputs["Base Color"], None
        if p.inputs["Emission Strength"].default_value > 0.3 and (p.inputs["Emission Color"].is_linked or sum(p.inputs["Emission Color"].default_value[:3]) > .1):
            source = p.inputs["Emission Color"]
        if source.is_linked:
            l.new(source.links[0].from_socket, em.inputs["Color"])
        else:
            val = source.default_value[:]
            em.inputs["Color"].default_value = val
        sortie = em.outputs[0]
        if m.name.startswith("Verre"):
            mix, tr = n.new("ShaderNodeMixShader"), n.new("ShaderNodeBsdfTransparent")
            mix.inputs[0].default_value = 0.62
            l.new(tr.outputs[0], mix.inputs[1])
            l.new(sortie, mix.inputs[2])
            sortie = mix.outputs[0]
        l.new(sortie, s.inputs["Surface"])


LO, HI = bornes()
LO[2] = SOL
couleur_seule()
for ob in list(sc.objects):
    if ob.type != "MESH":
        bpy.data.objects.remove(ob)
c = (LO + HI) / 2
R = 6000
me = bpy.data.meshes.new("sol")
me.from_pydata([(-R, -R, SOL), (R, -R, SOL), (R, R, SOL), (-R, R, SOL)], [], [(0, 1, 2, 3)])
sc.collection.objects.link(bpy.data.objects.new("sol", me))
mat = bpy.data.materials.new("sol")
mat.use_nodes = True
mat.node_tree.nodes.clear()
a, b = mat.node_tree.nodes.new("ShaderNodeEmission"), mat.node_tree.nodes.new("ShaderNodeOutputMaterial")
a.inputs[0].default_value = (0.16, 0.2, 0.1, 1)
mat.node_tree.links.new(a.outputs[0], b.inputs[0])
me.materials.append(mat)

# ---------------------------------------------------------------- photos
sc.render.engine = "CYCLES"
sc.cycles.device, sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.use_adaptive_sampling = "CPU", 8, False, False
sc.cycles.max_bounces = 0
sc.cycles.transparent_max_bounces = 4
sc.render.use_persistent_data = True
sc.world = bpy.data.worlds.new("noir")
sc.world.use_nodes = True
fond = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
fond.inputs[0].default_value = (0, 0, 0, 1)
vl = sc.view_layers[0]
vl.use_pass_z = True
sc.render.use_compositing = sc.render.use_sequencer = False
sc.view_settings.view_transform = "Standard"
s = sc.render.image_settings
if hasattr(s, "media_type"):
    s.media_type = "MULTI_LAYER_IMAGE"
s.file_format, s.color_depth = "OPEN_EXR_MULTILAYER", "32"
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.type, cam.data.clip_end = "ORTHO", 20000
sc.collection.objects.link(cam)
sc.camera = cam
ANGLES = [(a, e) for e, n in ((4, 12), (30, 12), (58, 8)) for a in np.arange(n) * 360 / n + (15 if e == 30 else 0)] + [(0, 89.9)]
tmp = tempfile.mkdtemp()
COINS = np.array([[(LO, HI)[i][0], (LO, HI)[j][1], (LO, HI)[k][2]] for i in (0, 1) for j in (0, 1) for k in (0, 1)])


def lire(f):
    """EXR à plusieurs couches -> couleur (h, l, 3), profondeur (h, l), ligne 0 en bas."""
    import OpenEXR                                                # pip install OpenEXR dans l'environnement de Blender
    with OpenEXR.File(f, separate_channels=True) as e:
        ch = {x: c for q in e.parts for x, c in q.channels.items()}   # une partie du fichier par passe
        n = list(ch)
        px = np.stack([np.asarray(ch[x].pixels, np.float32) for x in n], -1)[::-1]


    def canal(*fin):
        return next(i for i, x in enumerate(n) if any(x.endswith(y) for y in fin))
    return px[..., [canal("Combined.R"), canal("Combined.G"), canal("Combined.B")]].copy(), px[..., canal("Depth.Z", "Depth.V")].copy()


VUES = []
if o.photos and os.path.exists(o.photos):                        # photos déjà prises : on ne refait que la suite
    with open(o.photos, "rb") as fic:
        VUES = pickle.load(fic)
for i, (az, el) in enumerate([] if VUES else ANGLES):
    d = Vector((math.cos(math.radians(el)) * math.sin(math.radians(az)), -math.cos(math.radians(el)) * math.cos(math.radians(az)), math.sin(math.radians(el))))
    q = d.to_track_quat("Z", "Y").to_matrix()
    M = np.array(q)                                              # colonnes : droite, haut, vers l'oeil
    uv = (COINS - c) @ M[:, :2]
    m0, m1 = uv.min(0) - 10, uv.max(0) + 10
    centre = c + M[:, 0] * (m0 + m1)[0] / 2 + M[:, 1] * (m0 + m1)[1] / 2 + M[:, 2] * 4000
    if el < 80:                                                  # l'oeil ne passe jamais sous le sol
        centre = centre + M[:, 2] * 0
    cam.matrix_world = Matrix.Translation(centre) @ q.to_4x4()
    t = m1 - m0
    cam.data.ortho_scale = float(t.max())
    sc.render.resolution_x, sc.render.resolution_y = (np.ceil(t / t.max() * o.px)).astype(int).tolist()
    sc.render.resolution_percentage = 100
    sc.render.filepath = os.path.join(tmp, f"v{i:02d}.exr")
    bpy.ops.render.render(write_still=True)
    coul, prof = lire(sc.render.filepath)
    os.remove(sc.render.filepath)
    VUES.append((M, centre, float(t.max()) / max(coul.shape[:2]), coul.astype(np.float32), prof.astype(np.float32)))
    print(f"vue {i + 1}/{len(ANGLES)} az {az:.0f} el {el:.0f}", coul.shape, round(float(prof[prof < 1e5].min()), 1), flush=True)

if o.photos and not os.path.exists(o.photos):
    with open(o.photos, "wb") as fic:
        pickle.dump(VUES, fic)


def viser(v, P):
    """Points (n, 3) -> colonne, ligne, profondeur dans la vue, dedans ou non."""
    M, centre, k, coul, _ = v
    q = (P - centre) @ M
    h, l = coul.shape[:2]
    x, y = q[:, 0] / k + l / 2, q[:, 1] / k + h / 2
    ok = (x >= 0) & (x < l) & (y >= 0) & (y < h)
    return np.clip(x, 0, l - 1).astype(np.int32), np.clip(y, 0, h - 1).astype(np.int32), -q[:, 2], ok


# ---------------------------------------------------------------- volume creusé
pas = o.pas
g0 = LO - 3 * pas
g0[2] = SOL - 2 * pas
N = np.ceil((HI + 3 * pas - g0) / pas).astype(int) + 1
print("volume", N, N.prod() // 1000000, "M cubes", flush=True)
T = 2.5 * pas
F = np.full(N, -T, np.float32)
gx, gy = np.meshgrid(np.arange(N[0]), np.arange(N[1]), indexing="ij")
base = np.stack([gx.ravel(), gy.ravel()], 1) * pas + g0[:2]
for z in range(N[2]):
    P = np.column_stack([base, np.full(len(base), g0[2] + z * pas)])
    f = F[:, :, z].ravel()
    for v in VUES:
        x, y, d, ok = viser(v, P)
        f = np.maximum(f, np.where(ok, np.clip(v[4][y, x] - d, -T, T), T))
    F[:, :, z] = f.reshape(N[0], N[1])
if o.fermer:                                                     # bouche les petits creux qui mangent le budget de triangles
    from scipy import ndimage
    n = 2 * o.fermer + 1
    F = np.pad(F, o.fermer, constant_values=T)
    F = ndimage.maximum_filter(ndimage.minimum_filter(F, n), n)[(slice(o.fermer, -o.fermer),) * 3]
    q, _ = ndimage.label(F > 0)
    F[(F > 0) & (q != q[N[0] // 2, N[1] // 2, -1])] = -pas         # poches fermées : pleines
F[0], F[-1], F[:, 0], F[:, -1], F[:, :, -1] = T, T, T, T, T
F[:, :, 0] = -T

# ---------------------------------------------------------------- surface : un sommet par cube traversé, une facette par arête traversée
S = F > 0
cub = np.zeros(N - 1, np.uint8)
som, nb = np.zeros((*(N - 1), 3), np.float32), np.zeros(N - 1, np.float32)
for ax in range(3):
    A = np.moveaxis(F, ax, 0)
    B = np.moveaxis(S, ax, 0)
    trav = B[:-1] != B[1:]
    t = np.where(trav, A[:-1] / np.where(trav, A[:-1] - A[1:], 1), 0).astype(np.float32)
    b1, b2 = [k for k in range(3) if k != ax]
    for i in (0, 1):
        for j in (0, 1):
            coupe = (slice(None), slice(i, trav.shape[1] - 1 + i), slice(j, trav.shape[2] - 1 + j))
            w, tt = np.moveaxis(trav[coupe], 0, ax), np.moveaxis(t[coupe], 0, ax)
            nb += w
            som[..., ax] += tt * w
            som[..., b1] += i * w
            som[..., b2] += j * w
actif = nb > 0
num = np.full(N - 1, -1, np.int64)
num[actif] = np.arange(actif.sum())
V = (np.argwhere(actif) + som[actif] / nb[actif][:, None]) * pas + g0
Q = []
for ax in range(3):
    b1, b2 = (ax + 1) % 3, (ax + 2) % 3
    B = np.moveaxis(S, (ax, b1, b2), (0, 1, 2))
    I = np.moveaxis(num, (ax, b1, b2), (0, 1, 2))
    e = np.argwhere(B[:-1, 1:-1, 1:-1] != B[1:, 1:-1, 1:-1])
    q = np.stack([I[e[:, 0], e[:, 1] + i, e[:, 2] + j] for i, j in ((0, 0), (1, 0), (1, 1), (0, 1))], 1)
    inv = B[e[:, 0], e[:, 1] + 1, e[:, 2] + 1]                   # dehors en bas : on retourne
    q[inv] = q[inv][:, ::-1]
    Q.append(q)
Q = np.concatenate(Q)
del F, S, som, nb, num
print("surface brute", len(V), "sommets", len(Q), "facettes", flush=True)

# sol provisoire et miettes retirés
ga = Q[:, 0] >= 0
Q = Q[ga & ~((V[Q][:, :, 2] < SOL + 0.6 * pas).all(1))]
par = np.arange(len(V))
while True:                                                      # morceaux d'un seul tenant
    m = np.minimum.reduceat(par[Q].ravel(), np.arange(0, Q.size, 4))
    n2 = par.copy()
    np.minimum.at(n2, Q.ravel(), np.repeat(m, 4))
    n2 = n2[n2]
    if (n2 == par).all():
        break
    par = n2
taille = np.bincount(par[Q[:, 0]], minlength=len(V))
Q = Q[taille[par[Q[:, 0]]] > 60]
util, Q = np.unique(Q, return_inverse=True)
V, Q = V[util], Q.reshape(-1, 4)
for ob in list(sc.objects):
    bpy.data.objects.remove(ob)
me = bpy.data.meshes.new("enveloppe")
me.from_pydata(V.tolist(), [], Q.tolist())
ob = bpy.data.objects.new("enveloppe", me)
sc.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
for k in (0, 1):
    me.calc_loop_triangles()
    r = o.tri / len(me.loop_triangles)
    if k == 0:
        r = min(1, r * 4)
    d = ob.modifiers.new("d", "DECIMATE")
    d.ratio, d.use_collapse_triangulate = min(1, r), True
    bpy.ops.object.modifier_apply(modifier="d")
print("simplifié", len(me.polygons), flush=True)

# ---------------------------------------------------------------- quatre pièces, dépliées et colorées
v = np.array([x.co[:] for x in me.vertices])
t = np.array([p.vertices[:] for p in me.polygons])
g = v[t].mean(1)
if np.ptp(v[:, 2]) > np.ptp(v[:, 0]) * 1.3:                      # une tour se coupe en étages
    parts = np.searchsorted(np.quantile(g[:, 2], [.25, .5, .75]), g[:, 2])
else:
    e = (g[:, 0] > np.median(g[:, 0])).astype(int)
    parts = e * 2
    for k in (0, 1):
        parts[e == k] += g[e == k, 1] > np.median(g[e == k, 1])
bpy.data.objects.remove(ob)
R_ = o.texture
objs, total = [], 0
apercu = []
for k in range(4):
    tk = t[parts == k]
    ut, tk = np.unique(tk, return_inverse=True)
    tk = tk.reshape(-1, 3)
    vk = v[ut]
    nom = f"{o.nom}_loin_{k + 1}"
    me = bpy.data.meshes.new(nom)
    me.from_pydata(vk.tolist(), [], tk.tolist())
    me.validate()                                                # la simplification laisse parfois deux fois la même facette
    vk, tk = np.array([x.co[:] for x in me.vertices]), np.array([f.vertices[:] for f in me.polygons])
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(28))
    ob = bpy.data.objects.new(nom, me)
    sc.collection.objects.link(ob)
    me.uv_layers.new(name="UVMap")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0012, area_weight=0.6)
    bpy.ops.object.mode_set(mode="OBJECT")
    ob.select_set(False)
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2) * R_
    pos, nor, pris = np.zeros((R_, R_, 3)), np.zeros((R_, R_, 3)), np.zeros((R_, R_), bool)
    fn = np.cross(vk[tk[:, 1]] - vk[tk[:, 0]], vk[tk[:, 2]] - vk[tk[:, 0]])
    fn /= np.linalg.norm(fn, axis=1)[:, None] + 1e-12
    for i, u in enumerate(uv):                                   # chaque triangle colorie ses points
        a0, a1 = np.floor(u.min(0) - 1).astype(int).clip(0), np.ceil(u.max(0) + 1).astype(int).clip(None, R_)
        X, Y = np.meshgrid(np.arange(a0[0], a1[0]) + .5, np.arange(a0[1], a1[1]) + .5)
        D = np.array([u[1] - u[0], u[2] - u[0]])
        det = D[0, 0] * D[1, 1] - D[0, 1] * D[1, 0]
        if abs(det) < 1e-9 or not X.size:
            continue
        dx, dy = X - u[0, 0], Y - u[0, 1]
        b = (dx * D[1, 1] - dy * D[1, 0]) / det
        w = (dy * D[0, 0] - dx * D[0, 1]) / det
        bord = .75 * max(np.abs(D).sum() / abs(det), 1e-6)
        bord = min(bord, .8)
        dd = (b > -bord) & (w > -bord) & (b + w < 1 + bord)
        strict = (b >= 0) & (w >= 0) & (b + w <= 1)
        yy, xx = Y.astype(int), X.astype(int)
        ecr = strict | (dd & ~pris[yy, xx])
        b, w = b.clip(0, 1), w.clip(0, 1)
        p3 = vk[tk[i, 0]] + b[..., None] * (vk[tk[i, 1]] - vk[tk[i, 0]]) + w[..., None] * (vk[tk[i, 2]] - vk[tk[i, 0]])
        pos[yy[ecr], xx[ecr]], nor[yy[ecr], xx[ecr]] = p3[ecr], fn[i]
        pris[yy[strict], xx[strict]] = True
    masque = np.abs(nor).sum(2) > 0
    P, Nn = pos[masque], nor[masque]
    som_c, som_w = np.zeros((len(P), 3)), np.zeros(len(P))
    for vv in VUES:
        x, y, d, ok = viser(vv, P)
        face = (Nn @ vv[0][:, 2]).clip(0)
        ecart = np.abs(vv[4][y, x] - d)
        w = ok * face ** 4 * np.exp(-(ecart / (1.2 * pas)) ** 2) + 1e-9 * ok * (ecart < 6 * pas)
        som_c += vv[3][y, x] * w[:, None]
        som_w += w
    vu = som_w > 1e-12
    print(nom, len(tk), "triangles, texture remplie à", round(masque.mean() * 100), "%, points jamais vus", round((~vu).mean() * 100, 1), "%", flush=True)
    img = np.zeros((R_, R_, 3))
    plein = np.zeros((R_, R_), bool)
    ii = np.argwhere(masque)[vu]
    img[ii[:, 0], ii[:, 1]] = som_c[vu] / som_w[vu][:, None]
    plein[ii[:, 0], ii[:, 1]] = True
    moy = img[plein].mean(0)
    for _ in range(24):                                          # déborde autour des îlots
        nv, ct = np.zeros_like(img), np.zeros((R_, R_))
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            pl = np.roll(plein, (dy, dx), (0, 1))
            nv += np.roll(img, (dy, dx), (0, 1)) * pl[..., None]
            ct += pl
        a = ~plein & (ct > 0)
        img[a] = nv[a] / ct[a][:, None]
        plein |= a
    img[~plein] = moy
    srgb = np.where(img <= .0031308, img * 12.92, 1.055 * np.clip(img, 1e-6, None) ** (1 / 2.4) - .055).clip(0, 1)
    from PIL import Image
    f = os.path.join(DOSSIER, f"{nom}.png")
    Image.fromarray((srgb[::-1] * 255 + .5).astype(np.uint8)).save(f)
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    p = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    tx = m.node_tree.nodes.new("ShaderNodeTexImage")
    tx.image = bpy.data.images.load(f)
    m.node_tree.links.new(tx.outputs[0], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = .75
    me.materials.append(m)
    objs.append(ob)
    total += len(tk)
bpy.ops.object.select_all(action="DESELECT")
for ob in objs:
    ob.select_set(True)
glb = os.path.join(DOSSIER, f"{o.nom}_loin.glb")
bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_image_format="AUTO")
b = np.array([ob.bound_box for ob in objs]).reshape(-1, 3)
print("LOIN", total, "triangles,", os.path.getsize(glb) // 1024, "Ko, emprise", b.min(0).round(), b.max(0).round(), "complet", LO.round(), HI.round())
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(tempfile.gettempdir(), f"{o.nom}_loin.blend"), copy=True)
