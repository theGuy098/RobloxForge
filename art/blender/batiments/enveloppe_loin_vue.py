"""Images de contrôle d'une version lointaine : sh tools/blender/file4.sh art/blender/batiments/enveloppe_loin_vue.py -- <nom> [distance]"""
import math
import os
import sys

import bpy
from mathutils import Vector

RACINE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
nom, *reste = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(RACINE, "art/export/batiments", nom, f"{nom}_loin.glb"))
sc = bpy.context.scene
P = [o.matrix_world @ Vector(c) for o in sc.objects if o.type == "MESH" for c in o.bound_box]
lo, hi = [Vector(f(p[i] for p in P) for i in range(3)) for f in (min, max)]
c, r = (lo + hi) / 2, (hi - lo).length / 2
sc.render.engine, sc.cycles.samples, sc.cycles.device = "CYCLES", 16, "CPU"
sc.world = bpy.data.worlds.new("ciel")
sc.world.use_nodes = True
f = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
f.inputs[0].default_value, f.inputs[1].default_value = (.55, .7, .95, 1), .8
s = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
s.data.energy, s.rotation_euler = 3, (.8, .2, .6)
sc.collection.objects.link(s)
bpy.ops.mesh.primitive_plane_add(size=20000, location=(0, 0, -2))
m = bpy.data.materials.new("sol")
m.diffuse_color = (.2, .3, .15, 1)
bpy.context.object.data.materials.append(m)
m.use_nodes = True
next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs[0].default_value = (.12, .2, .08, 1)
sc.view_settings.view_transform = "Standard"
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.clip_end, cam.data.angle = 30000, math.radians(40)
sc.collection.objects.link(cam)
sc.camera = cam
sc.render.resolution_x, sc.render.resolution_y = 900, 900
D = os.path.join(RACINE, "art/preview/batiments", nom)
for i, (az, el, k) in enumerate(((25, 14, 2.6), (200, 35, 2.6), (0, 3, float(reste[0]) if reste else 1.8))):
    d = Vector((math.cos(math.radians(el)) * math.sin(math.radians(az)), -math.cos(math.radians(el)) * math.cos(math.radians(az)), math.sin(math.radians(el))))
    cam.location = c + d * r * k
    cam.location.z = max(cam.location.z, 20)
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(D, f"loin_{i}.png")
    bpy.ops.render.render(write_still=True)
from PIL import Image  # noqa: E402

im = Image.new("RGB", (2700, 900))
for i in range(3):
    im.paste(Image.open(os.path.join(D, f"loin_{i}.png")).convert("RGB"), (i * 900, 0))
    os.remove(os.path.join(D, f"loin_{i}.png"))
im.save(os.path.join(D, "loin.png"))
