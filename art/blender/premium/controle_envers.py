"""Contrôle des faces à l'envers sur les GLB exportés (ce que Roblox dessinera) : l'envers des faces ressort en magenta.
Les paires de faces jumelles (même sommets, sens opposés : feuilles, linges, disques) sont volontairement double face : elles sont rendues en gris.
Usage : bash tools/verrou_blender.sh blender --background --python art/blender/premium/controle_envers.py -- [lot_postes lot_etals ...]
Sortie : nombre de pixels magenta par modèle et par vue ; images dans art/preview/premium/mobilier_premium/envers/
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
EXP = os.path.join(ROOT, "art", "export", "premium", "mobilier_premium")
OUTD = os.path.join(ROOT, "art", "preview", "premium", "mobilier_premium", "envers")
os.makedirs(OUTD, exist_ok=True)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lots = args or sorted(f[:-4] for f in os.listdir(EXP) if f.endswith(".glb"))


def mats():
    mg = bpy.data.materials.new("controle")
    mg.use_nodes = True
    nt = mg.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dif = nt.nodes.new("ShaderNodeBsdfDiffuse")
    dif.inputs[0].default_value = (0.6, 0.6, 0.6, 1)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs[0].default_value = (1, 0, 1, 1)
    em.inputs[1].default_value = 3.0
    nt.links.new(geo.outputs["Backfacing"], mix.inputs[0])
    nt.links.new(dif.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    md = bpy.data.materials.new("double")
    md.use_nodes = True
    md.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.5, 0.6, 0.5, 1)
    md.use_backface_culling = False
    return mg, md


def twins(obj, mg, md):
    obj.data.materials.clear()
    obj.data.materials.append(mg)
    obj.data.materials.append(md)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    seen = {}
    for f in bm.faces:
        k = tuple(sorted(tuple(round(c, 3) for c in v.co) for v in f.verts))
        seen.setdefault(k, []).append(f)
    n2 = 0
    for fs in seen.values():
        if len(fs) > 1:
            for f in fs:
                f.material_index = 1
                n2 += 1
    bm.to_mesh(obj.data)
    bm.free()
    return n2


report = []
for lot in lots:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(EXP, lot + ".glb"))
    sc = bpy.context.scene
    mg, md = mats()
    roots = [o for o in sc.objects if o.parent is None and o.name.startswith("Mob_")]
    groups = {}
    for r in roots:
        meshes = [o for o in [r] + list(r.children_recursive) if o.type == "MESH"]
        groups[r.name[4:]] = (r, meshes)
        for o in meshes:
            twins(o, mg, md)
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.3, 0.35, 1)
    sc.world = w
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
    sun.data.energy = 3
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    cam.data.clip_end = 2000
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 4
    sc.render.resolution_x, sc.render.resolution_y = 480, 360
    for name, (r, meshes) in groups.items():
        for n2, (_, ms) in groups.items():
            for o in ms:
                o.hide_render = n2 != name
        pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        ctr = (lo + hi) / 2
        big = (hi - lo).length
        res = []
        for k, az in enumerate((35, 125, 215, 305)):
            a = math.radians(az)
            cam.location = ctr + Vector((math.cos(a) * math.cos(0.45), math.sin(a) * math.cos(0.45), math.sin(0.45))) * big * 1.1
            cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
            f = os.path.join(OUTD, f"{name}_{k}.png")
            sc.render.filepath = f
            bpy.ops.render.render(write_still=True)
            img = bpy.data.images.load(f)
            px = list(img.pixels)
            m = sum(1 for i in range(0, len(px), 4) if px[i] > 0.9 and px[i + 1] < 0.15 and px[i + 2] > 0.9)
            bpy.data.images.remove(img)
            res.append(m)
        print(f"ENVERS {lot} {name} magenta={res}", flush=True)
        report.append((name, res))
        if sum(res) == 0:
            for k in range(4):
                os.remove(os.path.join(OUTD, f"{name}_{k}.png"))
bad = [n for n, r in report if sum(r) > 30]
print("ENVERS_RESUME à voir :", bad, flush=True)
