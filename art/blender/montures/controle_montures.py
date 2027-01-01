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
POSES = json.loads(subprocess.run(["lune", "run", os.path.join(ICI, "poses.luau")], capture_output=True, text=True, cwd=RACINE, stdin=subprocess.DEVNULL).stdout)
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
racine = bpy.data.objects.new("Cavalier", None)
bpy.context.scene.collection.objects.link(racine)


def bloc(nom, a, b, l, e, mat):
    """Membre R15 de a à b (repère du bassin, avant -Y), section l x e."""
    a, b = V(a), V(b)
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.name, o.scale = nom, (l, e, (b - a).length)
    z = (b - a).normalized()
    x = (V((1, 0, 0)) - z * z.x).normalized()
    o.matrix_world = Matrix.Translation((a + b) / 2) @ Matrix((x, z.cross(x), z)).transposed().to_4x4() @ Matrix.Diagonal((l, e, (b - a).length, 1))
    bpy.ops.object.modifier_add(type="BEVEL")
    o.modifiers[0].width = .06
    o.data.materials.append(mat)
    o.parent = racine


bloc("Bassin", (0, 0, 0), (0, 0, .4), 2 * .9, .9, BAS)
bloc("Buste", (0, 0, .4), (0, -.08, 2.0), 1.9, .95, HAUT)
bloc("Tete", (0, -.1, 2.05), (0, -.1, 3.2), 1.15, 1.15, PEAU)
for s in (-1, 1):
    g, c = V((s * 1.12, -.72, -.62)), V((s * 1.20, -.55, -1.72))
    bloc("Cuisse", (s * .52, -.05, .12), g, .85, .85, BAS)
    bloc("Jambe", g + V((0, 0, .12)), c, .8, .8, BAS)
    bloc("Pied", c, c + V((0, -.08, -.30)), .82, 1.0, PEAU)
    bloc("Bras", (s * 1.38, -.05, 1.95), (s * 1.30, -.42, 1.0), .75, .8, HAUT)
    bloc("AvantBras", (s * 1.30, -.38, 1.08), (s * .72, -1.25, .78), .7, .7, PEAU)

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


def poser(nom):
    pose, H = POSES[nom], rig["hauteur"]
    pose = pose if isinstance(pose, dict) else {}
    M = {}
    for a in rig["articulations"]:
        t = pose.get(a["nom"], {})
        R = rot(*(math.degrees(t.get(k, 0)) for k in ("rx", "ry", "rz")))
        T = np.array(a["c0"], float) + [t.get(k, 0) * H for k in "xyz"]
        if a["parent"]:
            W, P = M[a["parent"]]
            M[a["nom"]] = (W @ R, P + W @ T)
        else:
            M[a["nom"]] = (R, T)
    bas = min((x @ M[art][0][1]).min() + M[art][1][1] for art, x in ((art, x @ B2J.T) for art, x in X.values()))

    def mat(art, dp=(0, 0, 0)):
        W, P = M[art]
        P = P + W @ np.array(dp) - [0, bas, 0]
        m = Matrix((B2J.T @ W @ B2J).tolist()).to_4x4()
        m.translation = V((B2J.T @ P).tolist())
        return m
    for o in pieces:
        o.matrix_world = mat(X[o][0])
    racine.matrix_world = mat("Colonne", rig["cavalier"]["c0"])
    return bas


def rendre(lacet, tangage, cavalier, titre):
    for o in racine.children:
        o.hide_render = not cavalier
    h = rig["hauteur"] if not cavalier else max(rig["hauteur"], rig["cavalier"]["assise"][1] + 3.5)
    c, a, e = V((0, 0, h * .47)), math.radians(lacet), math.radians(tangage)
    d = V((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = c + d * max(h, 7.2) * (2.25 if h > 7 else 1.95)
    cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    f = os.path.join(os.path.dirname(sortie), "_case.png")
    sc.render.filepath = f
    bpy.ops.render.render(write_still=True)
    im = Image.open(f).convert("RGB")
    ImageDraw.Draw(im).text((8, 6), titre, fill=(255, 255, 255), stroke_width=1, stroke_fill=(20, 20, 20))
    os.remove(f)
    return im


V_ = [("repos", 90, 4, 0, "profil"), ("repos", 0, 4, 0, "face"), ("repos", 35, 10, 0, "trois quarts"), ("repos", 35, 10, 1, "avec cavalier R15"),
      ("repos", 0, 6, 1, "cavalier, face"), ("marche_1", 90, 4, 0, "pas 1"), ("marche_2", 90, 4, 0, "pas 2"), ("marche_3", 45, 8, 1, "pas 3"),
      ("galop_1", 90, 4, 1, "galop 1"), ("galop_2", 90, 4, 0, "galop 2"), ("galop_3", 90, 4, 1, "galop 3"), ("galop_4", 40, 8, 1, "galop 4")]
ims = []
for p, l, t, c, n in V_:
    b = poser(p)
    ims.append(rendre(l, t, c, f"{ident} : {n}"))
    print(f"{n} : pied le plus bas {b:+.2f}")
im = Image.new("RGB", (PX * 4, PX * 3))
for i, x in enumerate(ims):
    im.paste(x, (PX * (i % 4), PX * (i // 4)))
im.save(sortie, quality=88)
