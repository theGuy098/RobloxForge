"""Contrôle d'une monture livrée : relit le GLB, l'articule avec les vraies poses du jeu, assoit un cavalier témoin (R15, 5 studs) et rend une planche.
    bash tools/verrou_blender.sh blender -b -P art/blender/montures/controle_montures.py -- <id> <sortie.png> [pixels par case]"""
import json
import math
import os
import subprocess
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector as V
from PIL import Image, ImageDraw

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.normpath(os.path.join(ICI, "..", "..", ".."))
for d in ("monstres_v2", "bestiaire"):
    sys.path.insert(0, os.path.join(ICI, "..", d))
from kit_anim import B2J, rot  # noqa: E402

ident, sortie, *q = sys.argv[sys.argv.index("--") + 1:]
PX = int(q[0]) if q else 340
D = os.path.join(RACINE, "art", "export", "montures", ident)
rig = json.load(open(os.path.join(D, "rig.json"), encoding="utf-8"))
def lune(*a):
    return json.loads(subprocess.run(["lune", "run", "tools/montures/planche_cavalier", *a], capture_output=True, text=True, cwd=RACINE, stdin=subprocess.DEVNULL, check=True).stdout)


POSES = lune()["cas"]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(D, f"{ident}.glb"))
bpy.context.view_layer.update()
A = {a["nom"]: a for a in rig["articulations"]}
pieces = [o for o in bpy.data.objects if o.type == "MESH"]
X, tris, ecart = {}, 0, 0
for o in pieces:
    art = o.name.split("__")[1]
    piv = B2J.T @ np.array(A[art]["pivot"])
    ecart = max(ecart, np.abs(np.array(o.matrix_world.translation) - piv).max())
    X[o] = (art, np.array([o.matrix_world @ v.co for v in o.data.vertices]) - piv)
    tris += len(o.data.polygons)
    for v, p in zip(o.data.vertices, X[o][1]):
        v.co = p
    o.parent = None
    o.matrix_world = Matrix()
    o.data.update()
    for mt in o.data.materials:                                    # comme Roblox : l'envers des faces ne se dessine pas
        mt.use_backface_culling = True
print(f"== {ident} relu : {len(pieces)} pièces, {tris} triangles, écart des pivots {ecart:.5f}")
assert tris == rig["triangles"] and ecart < 1e-3


def materiau(nom, c):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .8
    return m


PEAU, HAUT, BAS = materiau("peau", (.72, .43, .28)), materiau("haut", (.42, .12, .10)), materiau("bas", (.10, .12, .20))
# cavalier R15 de 5 studs : nom, parent, pivot, centre du bloc, taille, couleur (repère du jeu ; le même que tools/montures/planche_cavalier.py)
R15 = [("Root", None, (0, 0, 0), (0, 0, 0), (2, .4, 1), BAS), ("Waist", "Root", (0, .2, 0), (0, .8, 0), (2, 1.6, 1), HAUT), ("Neck", "Waist", (0, 1.6, 0), (0, .6, 0), (1.2, 1.2, 1.2), PEAU)]
for n, s in (("Left", -1), ("Right", 1)):
    R15 += [(n + "Hip", "Root", (s * .5, -.05, 0), (0, -.6, 0), (.95, 1.25, .95), BAS), (n + "Knee", n + "Hip", (0, -1.2, 0), (0, -.55, 0), (.9, 1.15, .9), BAS),
            (n + "Ankle", n + "Knee", (0, -1.15, 0), (0, -.15, -.1), (.95, .3, 1.15), PEAU), (n + "Shoulder", "Waist", (s * 1.42, 1.35, 0), (0, -.45, 0), (.8, 1.15, .85), HAUT),
            (n + "Elbow", n + "Shoulder", (0, -.95, 0), (0, -.5, 0), (.75, 1.0, .8), PEAU)]
MEMBRES = []
for n, _, _, centre, t, mt in R15:
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    for v in o.data.vertices:
        v.co = V((-v.co.x * t[0] - centre[0], v.co.y * t[2] + centre[2], v.co.z * t[1] + centre[1]))
    o.data.flip_normals()
    o.modifiers.new("b", "BEVEL").width = .06
    o.data.materials.append(mt)
    MEMBRES.append(o)

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples, sc.cycles.use_denoising = 20, True
sc.render.threads_mode, sc.render.threads = "FIXED", 2
sc.render.resolution_x = sc.render.resolution_y = PX
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("ciel")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .68, .85, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = .75
sl = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
sl.data.energy, sl.data.angle = 2.6, .05
sl.rotation_euler = (math.radians(48), 0, math.radians(35))
sc.collection.objects.link(sl)
bpy.ops.mesh.primitive_plane_add(size=80)
bpy.context.object.data.materials.append(materiau("sol", (.16, .24, .10)))
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.lens = 60
sc.collection.objects.link(cam)
sc.camera = cam


def tr4(W, P):
    m = Matrix((B2J.T @ W @ B2J).tolist()).to_4x4()
    m.translation = V((B2J.T @ P).tolist())
    return m


def poser(nom):
    pose, cav, H = POSES[nom]["monture"], POSES[nom]["cavalier"], rig["hauteur"]
    lire = lambda p, n: p[n] if isinstance(p, dict) and isinstance(p.get(n), dict) else {}
    M = {}
    for a in rig["articulations"]:
        t = lire(pose, a["nom"])
        R = rot(*(math.degrees(t.get(k, 0)) for k in ("rx", "ry", "rz")))
        T = np.array([t.get(k, 0) * H for k in "xyz"])
        if a["parent"]:
            W, P = M[a["parent"]]
            M[a["nom"]] = (W @ R, P + W @ (np.array(a["c0"], float) + T))
        else:
            M[a["nom"]] = (R, T)
    bas = min((x @ M[art][0][1]).min() + M[art][1][1] for art, x in ((art, x @ B2J.T) for art, x in X.values()))
    for art in M:
        M[art] = (M[art][0], M[art][1] - [0, bas, 0])
    for o in pieces:
        o.matrix_world = tr4(*M[X[o][0]])
    # cavalier : buste par Allures.cavalier, jambes et bras par Allures.membre (pied sur la planche de l'étrier, main aux rênes), comme dans le jeu
    W, P = M["Colonne"]
    P = P + W @ np.array(rig["cavalier"]["c0"])
    assise = np.array(rig["cavalier"]["assise"])
    C, dem = {}, {}
    for n, parent, pivot, *_ in R15[:3]:
        t = lire(cav, n)
        R = rot(*(math.degrees(t.get(k, 0)) for k in ("rx", "ry", "rz")))
        C[n] = (C[parent][0] @ R, C[parent][1] + C[parent][0] @ np.array(pivot, float)) if parent else (R, np.array([0, .2 + t.get("y", 0), 0]))
    piv = {n: np.array(p, float) for n, _, p, *_ in R15}
    for n, s in (("Left", -1), ("Right", 1)):
        dep = lambda par, q: list(C[par][1] + C[par][0] @ piv[q])
        pied = np.array(rig["harnais"]["pied"]) * [s, 1, 1] + [0, .3, 0] - assise
        main = np.array([.65 * s, .55, -1.2 + lire(cav, "Mains").get("z", 0)])
        dem[n + "jambe"] = {"depart": dep("Root", n + "Hip"), "cible": list(pied), "a": 1.2, "b": 1.15, "pole": [.6 * s, 0, -1], "sens": -1}
        dem[n + "bras"] = {"depart": dep("Waist", n + "Shoulder"), "cible": list(main), "a": .95, "b": 1.0, "pole": [s, -.6, .3], "sens": 1}
    f = sortie + ".json"
    json.dump(dem, open(f, "w"))
    rep = lune(f)
    os.remove(f)
    base = lambda q: np.column_stack([q["droite"], q["haut"], q["arriere"]])
    for n in ("Left", "Right"):
        for k, (a, b, c) in (("jambe", ("Hip", "Knee", "Ankle")), ("bras", ("Shoulder", "Elbow", None))):
            d, q = dem[n + k], rep[n + k]
            mil = np.array(d["depart"]) - base(q["un"])[:, 1] * d["a"]
            C[n + a], C[n + b] = (base(q["un"]), np.array(d["depart"])), (base(q["deux"]), mil)
            if c:
                C[n + c] = (np.eye(3), mil - base(q["deux"])[:, 1] * d["b"])
    for o, (n, *_) in zip(MEMBRES, R15):
        o.matrix_world = tr4(W @ C[n][0], P + W @ C[n][1])
    return bas


def rendre(lacet, tangage, cavalier, titre, zoom=None):
    for o in MEMBRES:
        o.hide_render = not cavalier
    h = rig["hauteur"] if not cavalier else max(rig["hauteur"], rig["cavalier"]["assise"][1] + 3.5)
    c, a, e = V((0, 0, h * .47)), math.radians(lacet), math.radians(tangage)
    d = V((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    bpy.context.view_layer.update()
    ys = [(o.matrix_world @ v.co).y for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Monstre_") for v in o.data.vertices]
    c.y = (min(ys) + max(ys)) / 2 * abs(math.sin(a))                                   # cadre les longues queues en entier
    cam.location = c + d * max(max(h, 7.2) * (2.25 if h > 7 else 1.95), (max(ys) - min(ys)) * abs(math.sin(a)) * 1.72)
    if zoom:
        cam.location = V(zoom) + d * 7
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    f = os.path.join(os.path.dirname(sortie), "_case.png")
    sc.render.filepath = f
    bpy.ops.render.render(write_still=True)
    im = Image.open(f).convert("RGB")
    ImageDraw.Draw(im).text((8, 6), titre, fill=(255, 255, 255), stroke_width=1, stroke_fill=(20, 20, 20))
    os.remove(f)
    return im


G, A_ = rig["garrot"], rig["cavalier"]["assise"][1]
V_ = [("arret", 90, 4, 0, "profil"), ("arret", 0, 4, 0, "face"), ("arret", 35, 10, 0, "trois quarts"), ("arret", 35, 10, 1, "avec cavalier R15"),
      ("arret", 90, 4, 1, "cavalier, profil"), ("arret", 150, 12, 1, "cavalier, dos"), ("pas_1", 90, 4, 0, "pas"), ("pas_2", 45, 8, 1, "pas 2"),
      ("galop_1", 90, 4, 1, "galop 1"), ("galop_2", 90, 4, 0, "galop 2"), ("galop_1", 115, 25, 0, "galop, croupe", (0, .9, G * .9)), ("arret", 60, 2, 1, "pied et etrier", (.8, .4, A_ - 1.3))]
ims = []
for p, l, t, c, n, *z in V_:
    b = poser(p)
    ims.append(rendre(l, t, c, f"{ident} : {n}", *z))
    print(f"{n} : pied le plus bas {b:+.2f}")
im = Image.new("RGB", (PX * 4, PX * 3))
for i, x in enumerate(ims):
    im.paste(x, (PX * (i % 4), PX * (i // 4)))
im.save(sortie, quality=88)
