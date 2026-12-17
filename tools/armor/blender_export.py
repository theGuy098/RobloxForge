"""Exporte les 108 armures en maillages .glb (Blender headless, module bpy) à partir de tools/armor/spec.py,
et rend une planche d'aperçu. Les maillages sont posés sur un mannequin R15 aux proportions standard.
Usage : python3 -m tools.armor.blender_export [--only prefixe] [--sheet]
Sorties : art/armor/glb/<id>.glb, art/armor/preview/*.png"""
import math, os, sys
import bpy
from mathutils import Vector
from . import spec

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "art", "armor")
S = 1.0  # 1 stud = 1 unité Blender
# os : (taille, centre) du mannequin R15 ; Roblox : Y haut, -Z devant -> Blender : Z haut, -Y devant
BONES = {
    "Head": ((1.3, 1.3, 1.3), (0, 4.5, 0)), "UpperTorso": ((2, 1.6, 1), (0, 3.2, 0)), "LowerTorso": ((2, 0.4, 1), (0, 2.2, 0)),
    "LeftUpperArm": ((1, 1.2, 1), (1.5, 3.5, 0)), "RightUpperArm": ((1, 1.2, 1), (-1.5, 3.5, 0)),
    "LeftLowerLeg": ((1, 1.2, 1), (0.5, 0.8, 0)), "RightLowerLeg": ((1, 1.2, 1), (-0.5, 0.8, 0)),
    "LeftFoot": ((1, 0.3, 1), (0.5, 0.05, 0)), "RightFoot": ((1, 0.3, 1), (-0.5, 0.05, 0)),
    "LeftUpperLeg": ((1, 0.8, 1), (0.5, 1.7, 0)), "RightUpperLeg": ((1, 0.8, 1), (-0.5, 1.7, 0)),
    "LeftLowerArm": ((1, 1.1, 1), (1.5, 2.5, 0)), "RightLowerArm": ((1, 1.1, 1), (-1.5, 2.5, 0)),
    "LeftHand": ((1, 0.3, 1), (1.5, 1.85, 0)), "RightHand": ((1, 0.3, 1), (-1.5, 1.85, 0)),
}
BASE = {"tissu": (0.78, 0.75, 0.66), "cuir": (0.43, 0.30, 0.20), "plaque": (0.49, 0.52, 0.58)}
PAL = {  # main teinte, accent, lueur (sRGB 0-1)
    "braise": ((.59, .24, .16), (.92, .51, .20), (1, .67, .27)), "givre": ((.47, .63, .78), (.78, .90, .98), (.59, .86, 1)),
    "foudre": ((.43, .43, .59), (.90, .86, .47), (1, .96, .55)), "ombre": ((.24, .20, .31), (.51, .35, .67), (.75, .43, 1)),
    "lumiere": ((.88, .84, .71), (1, .86, .51), (1, .96, .75)), "sang": ((.47, .12, .16), (.75, .20, .24), (1, .27, .31)),
    "vent": ((.59, .75, .67), (.82, .94, .90), (.67, 1, .86)), "nature": ((.31, .43, .24), (.59, .47, .27), (.59, .90, .39)),
    "pierre": ((.51, .47, .43), (.71, .65, .55), (.86, .75, .47)), "acier": ((.59, .61, .66), (.80, .82, .86), (.86, .92, 1)),
    "arcane": ((.27, .27, .55), (.63, .51, .90), (.59, .71, 1)), "venin": ((.27, .35, .20), (.47, .59, .24), (.59, 1, .35)),
}


def to_blender(v):  # (x, y, z) Roblox -> Blender
    return Vector((v[0], -v[2], v[1]))


def mat(name, color, glow=False, rough=0.6, metal=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = (*color, 1)
        b.inputs["Emission Strength"].default_value = 1.6
    return m


def make_part(p, material, theme):
    size, center = BONES[p["bone"]]
    sx, sy, sz = (p["size"][0] * size[0], p["size"][1] * size[1], p["size"][2] * size[2])
    pos = (center[0] + p["pos"][0] * size[0], center[1] + p["pos"][1] * size[1], center[2] + p["pos"][2] * size[2])
    shape = p["shape"]
    if shape == "ball":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=0.5)
    elif shape == "cylinder":
        bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.5, depth=1)
        bpy.context.object.rotation_euler = (0, math.radians(90), 0)
        bpy.ops.object.transform_apply(rotation=True)
    elif shape == "wedge":  # pointe (cône à base carrée) : plus net que le coin de Parts
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.5 * 1.41, radius2=0.0, depth=1)
        bpy.context.object.rotation_euler = (0, 0, math.radians(45))
        bpy.ops.object.transform_apply(rotation=True)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    o.scale = (sx, sz, sy) if False else (sx, sz, sy)
    o.location = to_blender(pos)
    rx, ry, rz = (math.radians(a) for a in p["rot"])
    o.rotation_euler = (rx, -rz, ry) if any(p["rot"]) else (0, 0, 0)
    bpy.ops.object.transform_apply(scale=True)
    if shape not in ("ball", "wedge"):
        bev = o.modifiers.new("b", "BEVEL")
        bev.width = 0.07
        bev.segments = 3
    bpy.ops.object.shade_smooth()
    pal = PAL[theme]
    col = {"main": tuple(a * 0.5 + b * 0.5 for a, b in zip(BASE[material], pal[0])) if material != "plaque" else tuple(a * 0.78 + b * 0.22 for a, b in zip(BASE[material], pal[0])),
           "trim": pal[1], "glow": pal[2], "dark": tuple(0.13 * 0.75 + c * 0.25 for c in pal[0]),
           "cloth": tuple(c * 0.85 for c in pal[0]), "gold": (0.84, 0.69, 0.31), "metal": BASE["plaque"]}[p["col"]]
    metallic = p["col"] in ("gold", "metal") or (material == "plaque" and not p["glow"] and p["col"] != "cloth")
    o.data.materials.append(mat(f"{material}_{theme}_{p['col']}_{int(p['glow'])}", col, p["glow"], 0.35 if material == "plaque" else 0.8,
                                0.7 if metallic else 0.0))
    return o


def build(pid, parts, clear=True):
    if clear:
        for o in list(bpy.data.objects):
            if o.name not in ("sun", "cam"):
                bpy.data.objects.remove(o, do_unlink=True)
    _, material, _, idx = pid.split("_")
    theme = spec.THEMES[int(idx) - 1]
    objs = [make_part(p, material, theme) for p in parts]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    bpy.context.object.name = pid
    return bpy.context.object


def export(pid, parts, glb_dir):
    o = build(pid, parts)
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(glb_dir, pid + ".glb"), export_format="GLB", use_selection=True, export_apply=True)


def sheets():
    os.makedirs(os.path.join(ROOT, "preview"), exist_ok=True)
    for mat in spec.MATERIALS:
        for slot in spec.SLOTS:
            ids = [f"armure_{mat}_{slot}_{i:02d}" for i in range(1, 13)]
            render_sheet(ids, os.path.join(ROOT, "preview", f"{mat}_{slot}.png"), 224)


def render_sets(out_dir, size=520):
    """Rendu d'ensembles complets (casque + plastron + bottes) sur mannequin, vus de trois quarts."""
    from PIL import Image
    os.makedirs(out_dir, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.world = scene.world or bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.16, 0.17, 0.2, 1)
    bg.inputs["Strength"].default_value = 1.2
    if "sun" not in bpy.data.objects:
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy = 4
        sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
        scene.collection.objects.link(sun)
    allp = spec.pieces()
    tiles = []
    for mat_name in spec.MATERIALS:
        for idx in (1, 2, 5, 11):
            first = True
            for slot in spec.SLOTS:
                pid = f"armure_{mat_name}_{slot}_{idx:02d}"
                build(pid, allp[pid], clear=first)
                first = False
            for name, (sz, ct) in BONES.items():
                bpy.ops.mesh.primitive_cube_add(size=1)
                m = bpy.context.object
                m.name = "mannequin_" + name
                m.scale = (sz[0], sz[2], sz[1])
                m.location = to_blender(ct)
                m.data.materials.append(mat("mannequin", (0.35, 0.33, 0.32)))
            cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
            if "cam" not in scene.objects:
                scene.collection.objects.link(cam)
            cam.data.type = "ORTHO"
            cam.data.ortho_scale = 7.2
            center = Vector((0, 0, 2.6))
            cam.location = center + Vector((-4.5, 8.0, 1.2))
            cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
            scene.camera = cam
            path = os.path.join(out_dir, f"_{mat_name}_{idx}.png")
            scene.render.filepath = path
            bpy.ops.render.render(write_still=True)
            tiles.append(Image.open(path).convert("RGB"))
            os.remove(path)
    cols = 4
    sheet = Image.new("RGB", (cols * size, ((len(tiles) + cols - 1) // cols) * size))
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % cols) * size, (i // cols) * size))
    sheet.save(os.path.join(out_dir, "ensembles.png"))


def main():
    if "--sets" in sys.argv:
        render_sets(os.path.join(ROOT, "preview"))
        return
    if "--sheets" in sys.argv:
        sheets()
        return
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    glb = os.path.join(ROOT, "glb")
    os.makedirs(glb, exist_ok=True)
    n = 0
    for pid, parts in spec.pieces().items():
        if only and not pid.startswith(only):
            continue
        export(pid, parts, glb)
        n += 1
    print(n, "maillages exportés")



def render_sheet(pids, out_png, size=256):
    """Planche d'aperçu : chaque pièce vue de trois quarts (rendu Workbench, CPU)."""
    from PIL import Image
    tmp = os.path.join(ROOT, "preview", "_tmp")
    os.makedirs(tmp, exist_ok=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"  # pas de GPU ici : Cycles CPU, peu d'échantillons
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.film_transparent = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.16, 0.17, 0.2, 1)
    bg.inputs["Strength"].default_value = 1.2
    if "sun" not in bpy.data.objects:
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy = 4
        sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
        scene.collection.objects.link(sun)
    tiles = []
    allp = spec.pieces()
    for pid in pids:
        o = build(pid, allp[pid])
        for name, (sz, ct) in BONES.items():  # mannequin gris (aperçu seulement, hors export)
            bpy.ops.mesh.primitive_cube_add(size=1)
            m = bpy.context.object
            m.name = "mannequin_" + name
            m.scale = (sz[0], sz[2], sz[1])
            m.location = to_blender(ct)
            m.data.materials.append(mat("mannequin", (0.35, 0.33, 0.32)))
        bpy.context.view_layer.update()
        corners = [o.matrix_world @ Vector(c) for c in o.bound_box]
        mn = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
        mx = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
        center, dim = (mn + mx) / 2, max((mx - mn).length, 1.0)
        cam = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        if "cam" not in bpy.context.scene.objects:
            bpy.context.scene.collection.objects.link(cam)
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = max(dim * 1.6, 3.0)
        cam.location = center + Vector((-dim * 0.9, -dim * 2.0, dim * 0.5))
        cam.rotation_euler = (center - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.camera = cam
        path = os.path.join(tmp, pid + ".png")
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        tiles.append(Image.open(path).convert("RGB"))
    cols = 4
    rows = (len(tiles) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * size, rows * size))
    for i, t in enumerate(tiles):
        sheet.paste(t, ((i % cols) * size, (i // cols) * size))
    sheet.save(out_png)


if __name__ == "__main__":
    main()
