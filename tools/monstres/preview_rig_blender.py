"""Rend les poses d'un monstre riggé (partie Blender de tools/monstres/anim_preview.py).

tools/blender/blender --background --python tools/monstres/preview_rig_blender.py -- <id> <poses.jsonl> <dossier_sortie> [vue]
vue : cote (défaut), dessus, face, trois_quarts
"""
import bpy, sys, json, math, pathlib
import numpy as np
from mathutils import Vector

ID, POSES, OUT = sys.argv[sys.argv.index("--") + 1:][:3]
VUE = (sys.argv[sys.argv.index("--") + 1:] + ["cote"])[3]
DEPOT = pathlib.Path(__file__).resolve().parents[2]
rig = json.loads((DEPOT / "art/export/rigs_fiches" / f"{ID}.json").read_text())
SQ = json.loads((pathlib.Path(__file__).with_name("squelettes.json")).read_text())
parents = {"Racine": None}
for b, p in SQ[rig["morphotype"]]:
    parents[b] = p
H = rig["hauteur"]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(DEPOT / "art/export/rigs_fiches" / f"{ID}.glb"))
parts = [o for o in bpy.data.objects if o.type == "MESH" and "__" in o.name]


def vers_jeu(v):  # Blender -> jeu : (-x, z, y)
    return np.stack([-v[:, 0], v[:, 2], v[:, 1]], axis=1)


def vers_blender(v):
    return np.stack([-v[:, 0], v[:, 2], v[:, 1]], axis=1)  # involutive


rest = {}
for o in parts:
    mw = np.array(o.matrix_world)
    co = np.array([tuple(v.co) for v in o.data.vertices])
    w = (np.c_[co, np.ones(len(co))] @ mw.T)[:, :3]
    rest[o.name] = vers_jeu(w)
    o.data.transform(o.matrix_world)
    o.parent = None
    o.matrix_world = o.matrix_world.Identity(4)
piv = {b: vers_jeu(np.array([p]))[0] for b, p in rig["pivots"].items()}


def rot(rx, ry, rz):
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Ry @ Rx @ Rz


def mat4(R, t):
    M = np.eye(4)
    M[:3, :3] = R
    M[:3, 3] = t
    return M


def monde(pose):
    W = {}
    def get(b):
        if b in W:
            return W[b]
        tr = pose.get(b)
        if tr:
            x, y, z, rx, ry, rz = tr
            T = mat4(rot(rx, ry, rz), np.array([x, y, z]) * H)
        else:
            T = np.eye(4)
        p = piv.get(b, np.zeros(3))
        J = mat4(np.eye(3), p) @ T @ mat4(np.eye(3), -p)
        par = parents.get(b)
        W[b] = (get(par) @ J) if par else J
        return W[b]
    for b in parents:
        get(b)
    return W


import os, colorsys
if os.environ.get("DEBUG_BONES"):
    couleurs = {}
    for o in parts:
        bone = o.name.split("__")[1]
        if bone not in couleurs:
            h = (len(couleurs) * 0.137) % 1.0
            m = bpy.data.materials.new(bone)
            m.diffuse_color = (*colorsys.hsv_to_rgb(h, 0.85, 0.95), 1)
            m.use_nodes = True
            m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = m.diffuse_color
            couleurs[bone] = m
        o.data.materials.clear()
        o.data.materials.append(couleurs[bone])

# Décor : sol + lumière + caméra.
bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0))
sol = bpy.context.active_object
mat = bpy.data.materials.new("sol")
mat.diffuse_color = (0.45, 0.5, 0.6, 1)
sol.data.materials.append(mat)
sun = bpy.data.lights.new("sun", "SUN")
sun.energy = 3.5
so = bpy.data.objects.new("sun", sun)
so.rotation_euler = (math.radians(50), 0, math.radians(30))
bpy.context.scene.collection.objects.link(so)
w = bpy.data.worlds.new("w")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.75, 0.9, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
bpy.context.scene.world = w
cam = bpy.data.cameras.new("cam")
cam.type = "ORTHO"
tout = np.vstack([v for v in rest.values()]); etendue = max(H, float(np.ptp(tout[:, 0])), float(np.ptp(tout[:, 2]))); cam.ortho_scale = etendue * 1.25
co = bpy.data.objects.new("cam", cam)
bpy.context.scene.collection.objects.link(co)
bpy.context.scene.camera = co
D = 20
if VUE == "cote":
    co.location = (D, 0, H * 0.5); co.rotation_euler = (math.radians(90), 0, math.radians(90))
elif VUE == "dessus":
    co.location = (0, 0, D); co.rotation_euler = (0, 0, 0)
elif VUE == "face":
    co.location = (0, -D, H * 0.5); co.rotation_euler = (math.radians(90), 0, 0)
else:
    cam.type = "PERSP"; cam.lens = 50
    co.location = (H * 1.4, -H * 2.2, H * 0.9)
    d = Vector((0, 0, H * 0.45)) - co.location
    co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 10
sc.cycles.device = "CPU"
sc.render.resolution_x, sc.render.resolution_y = 360, 300
sc.render.image_settings.file_format = "PNG"
sc.view_settings.view_transform = "Standard"

pathlib.Path(OUT).mkdir(parents=True, exist_ok=True)
for ligne in pathlib.Path(POSES).read_text().splitlines():
    if not ligne.strip():
        continue
    fr = json.loads(ligne)
    W = monde(fr["pose"])
    for o in parts:
        _, bone, _ = o.name.split("__")
        M = W.get(bone, np.eye(4))
        v = rest[o.name]
        nv = (np.c_[v, np.ones(len(v))] @ M.T)[:, :3]
        bl = vers_blender(nv)
        o.data.vertices.foreach_set("co", bl.reshape(-1))
        o.data.update()
    sc.render.filepath = str(pathlib.Path(OUT) / f"{fr['anim']}_{fr['i']:02d}.png")
    bpy.ops.render.render(write_still=True)
print("rendu fini")
