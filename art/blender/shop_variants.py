"""Devantures modulaires pour les rez-de-chaussée 'boutiques' (kit de bâtiments).

Produit :
- art/export/boutiques.glb : 20 devantures (5 types x 4 largeurs), pivot à l'origine.
- art/export/variantes.json : description des variantes.
- art/preview/ville_variantes.png : 6 bâtiments identiques aux apparences différentes.

Usage : blender --background --python art/blender/shop_variants.py
"""
import importlib.util
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(HERE)
from common import EXPORT, PREVIEW, Builder, material, reset  # noqa: E402

KIT_PATH = os.path.join(HERE, "kit.py")
WIDTHS = [18, 24, 30, 38]
TRI_BUDGET = 600


def load_kit():
    """Importe kit.py sans exécuter son appel main() de bas de fichier."""
    with open(KIT_PATH, encoding="utf-8") as f:
        src = f.read()
    assert src.count("\nmain()") == 1, "kit.py : appel main() introuvable"
    src = src.replace("\nmain()", "\n")
    spec = importlib.util.spec_from_file_location("kit", KIT_PATH)
    mod = importlib.util.module_from_spec(spec)
    sys.modules["kit"] = mod
    exec(compile(src, KIT_PATH, "exec"), mod.__dict__)
    return mod


kit = load_kit()

# Couleurs des devantures (une par groupe de mesh : nom = couleur).
COL = {
    "bois": (150, 108, 70), "fer": (80, 84, 90), "or": (232, 190, 84), "creme": (246, 236, 214),
    "rouge": (196, 64, 56), "pain": (222, 170, 96),
    "gris": (92, 96, 104), "gris_clair": (150, 154, 160), "verre": (215, 236, 240),
    "vert": (96, 164, 110), "vert_clair": (176, 218, 170),
    "fiole_rouge": (210, 70, 80), "fiole_bleu": (70, 120, 210), "fiole_jaune": (240, 200, 70),
    "bleu": (70, 120, 200), "bleu_clair": (160, 200, 240),
    "rouleau_rouge": (190, 60, 70), "rouleau_jaune": (240, 200, 80),
    "rouleau_vert": (90, 170, 120), "rouleau_bleu": (80, 110, 200),
    "rose": (236, 130, 165), "rose_clair": (252, 214, 226), "terre": (180, 110, 74),
}


def bx(b, k, c, s, tilt=None):
    b.box(k, COL[k], c, s, tilt=tilt)


def tb(b, k, a, e, r1, r2=None, sides=8):
    b.tube(k, COL[k], a, e, r1, r1 if r2 is None else r2, sides)


def sph(b, k, c, r):
    """Sphère basse résolution (80 triangles)."""
    bm = b.bm(k, COL[k])
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=r, matrix=Matrix.Translation(c))


# ---------------------------------------------------------------- enseignes (ys = centre de l'enseigne)

def sign_boulangerie(b, ys):
    tb(b, "or", (0, ys + 0.15, 10.7), (0, ys - 0.15, 10.7), 1.1, sides=12)
    tb(b, "pain", (-0.7, ys - 0.5, 10.7), (0.7, ys - 0.5, 10.7), 0.35, sides=6)


def sign_forge(b, ys):
    bx(b, "bois", (0, ys, 10.6), (0.35, 0.35, 2.0))
    bx(b, "fer", (0, ys, 11.5), (2.0, 0.8, 0.7))


def sign_apothicaire(b, ys):
    sph(b, "vert", (0, ys, 10.0), 0.9)
    tb(b, "verre", (0, ys, 10.9), (0, ys, 11.7), 0.3, 0.22)


def sign_tisserand(b, ys):
    tb(b, "bleu", (-1.0, ys, 10.7), (1.0, ys, 10.7), 0.9, sides=10)


def sign_fleuriste(b, ys):
    sph(b, "rose", (0, ys, 10.6), 1.0)
    bx(b, "vert", (0, ys, 9.5), (0.22, 0.22, 0.8))


# ---------------------------------------------------------------- étals (yw = plan du mur)

def stall_boulangerie(b, w, yw, hw):
    bx(b, "bois", (0, yw - 1.9, 1.3), (w - 4.0, 2.2, 2.6))
    n = min(6, max(3, int(w // 5)))
    for i in range(n):
        x = -hw + (i + 0.5) * 2 * hw / n
        tb(b, "pain", (x - 0.6, yw - 1.9, 3.1), (x + 0.6, yw - 1.9, 3.1), 0.5, sides=6)


def stall_forge(b, w, yw, hw):
    bx(b, "fer", (0, yw - 2.0, 0.9), (1.4, 1.2, 1.8))
    bx(b, "fer", (0, yw - 2.0, 2.2), (2.6, 1.3, 0.7))
    for x in (-hw + 1.6, hw - 1.6):
        tb(b, "bois", (x, yw - 2.2, 0.0), (x, yw - 2.2, 2.4), 1.0)
        tb(b, "fer", (x, yw - 2.2, 0.5), (x, yw - 2.2, 0.7), 1.08)
        tb(b, "fer", (x, yw - 2.2, 1.9), (x, yw - 2.2, 2.1), 1.08)


def stall_apothicaire(b, w, yw, hw):
    for z in (2.4, 4.6):
        bx(b, "bois", (0, yw - 1.0, z), (w - 4.0, 1.0, 0.35))
    n = min(8, max(3, int(w // 5)))
    keys = ["fiole_rouge", "fiole_bleu", "fiole_jaune"]
    for i in range(n):
        x = -hw + (i + 0.5) * 2 * hw / n
        z = 2.575 if i % 2 == 0 else 4.775
        tb(b, keys[i % 3], (x, yw - 1.0, z), (x, yw - 1.0, z + 1.3), 0.42, 0.36, sides=6)


def stall_tisserand(b, w, yw, hw):
    bx(b, "bois", (0, yw - 1.9, 1.3), (w - 4.0, 2.2, 2.6))
    keys = ["rouleau_rouge", "rouleau_jaune", "rouleau_vert", "rouleau_bleu"]
    n = min(7, max(3, int(w // 5)))
    for i in range(n):
        x = -hw + (i + 0.5) * 2 * hw / n
        tb(b, keys[i % 4], (x, yw - 1.2, 3.2), (x, yw - 2.6, 3.2), 0.6)


def stall_fleuriste(b, w, yw, hw):
    keys = ["rose", "rose_clair", "rose"]
    for i, x in enumerate((-hw + 2.5, 0.0, hw - 2.5)):
        bx(b, "terre", (x, yw - 2.0, 1.4), (2.2, 2.2, 2.8))
        sph(b, keys[i], (x, yw - 2.0, 3.6), 1.1)


TYPES = {
    "boulangerie": {"awning": ("rouge", "creme"), "sign": sign_boulangerie, "stall": stall_boulangerie},
    "forge": {"awning": ("gris", "gris_clair"), "sign": sign_forge, "stall": stall_forge},
    "apothicaire": {"awning": ("vert", "vert_clair"), "sign": sign_apothicaire, "stall": stall_apothicaire},
    "tisserand": {"awning": ("bleu", "bleu_clair"), "sign": sign_tisserand, "stall": stall_tisserand},
    "fleuriste": {"awning": ("rose", "rose_clair"), "sign": sign_fleuriste, "stall": stall_fleuriste},
}


def devanture(b, kind, w):
    """Devanture posée devant le plan de façade du rez-de-chaussée, au sol (z = 0)."""
    spec = TYPES[kind]
    yw = -kit.DEPTH / 2 - 0.4  # plan de la façade côté rue (le mur du RDC)
    hw = w / 2 - 0.9
    for s in (-1, 1):
        bx(b, "bois", (s * (hw - 0.4), yw - 3.9, 4.3), (0.5, 0.5, 8.6))
    n = max(4, int(w // 5))
    sw = 2 * hw / n
    tilt = Matrix.Rotation(math.radians(18), 4, "X")
    for i in range(n):
        bx(b, spec["awning"][i % 2], (-hw + (i + 0.5) * sw, yw - 2.0, 8.9), (sw, 4.0, 0.3), tilt=tilt)
    bx(b, "fer", (0, yw - 1.4, 12.0), (0.25, 2.8, 0.25))
    bx(b, "fer", (0, yw - 2.8, 11.95), (0.12, 0.12, 0.3))
    spec["sign"](b, yw - 2.8)
    spec["stall"](b, w, yw, hw)


# ---------------------------------------------------------------- export des devantures

def export_boutiques():
    reset()
    roots, report = [], {}
    for kind in TYPES:
        for w in WIDTHS:
            name = f"boutique_{kind}_{w}"
            b = Builder(name)
            devanture(b, kind, w)
            root, rep = b.finish((0, 0, 0))
            tris = sum(v["tris"] for v in rep.values())
            assert tris < TRI_BUDGET, f"{name}: {tris} triangles"
            report[name] = tris
            roots.append(root)
    bpy.ops.object.select_all(action="DESELECT")
    for root in roots:
        root.select_set(True)
        for child in root.children:
            child.select_set(True)
    os.makedirs(EXPORT, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(EXPORT, "boutiques.glb"), export_format="GLB", use_selection=True)
    return report


def write_json():
    data = {
        "devantures": list(TYPES),
        "largeurs": WIDTHS,
        "cheminee": [True, False],
        "regle": "devanture seulement si le rez-de-chaussée est 'boutiques' ou 'atelier'; "
                 "étages entre 1 et le maximum du modèle",
    }
    os.makedirs(EXPORT, exist_ok=True)
    with open(os.path.join(EXPORT, "variantes.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)


# ---------------------------------------------------------------- aperçu ville

def build_variant(tag, x, floors, kind, chimney_on, w=24):
    """Même modèle (rdc boutiques, toit pignon) ; seuls devanture, étages et cheminée varient."""
    kit.use_palette("creme")
    parent = bpy.data.objects.new(tag, None)
    bpy.context.scene.collection.objects.link(parent)
    parent.location = (x, 0, 0)

    def attach(b, z):
        root, _ = b.finish((0, 0, z))
        root.parent = parent

    b = Builder(f"{tag}_rdc")
    kit.module_fn("rdc", "boutiques")(b, w)
    attach(b, 0.0)
    if kind:
        b = Builder(f"{tag}_devanture")
        devanture(b, kind, w)
        attach(b, 0.0)
    for i in range(floors):
        b = Builder(f"{tag}_etage{i}")
        kit.module_fn("etage", "classique")(b, w)
        attach(b, kit.GROUND_H + i * kit.FLOOR_H)
    orig = kit.chimney
    if not chimney_on:
        kit.chimney = lambda *a: None  # toit sans cheminée, restauré juste après
    try:
        b = Builder(f"{tag}_toit")
        kit.module_fn("toit", "pignon")(b, w)
        attach(b, kit.GROUND_H + floors * kit.FLOOR_H)
    finally:
        kit.chimney = orig


def render_warm(path, target, distance, height, res):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.62, 0.80, 0.96, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun_data = bpy.data.lights.new("soleil", "SUN")
    sun_data.energy = 4.0
    sun_data.color = (1.0, 0.85, 0.62)
    sun = bpy.data.objects.new("soleil", sun_data)
    sun.rotation_euler = (math.radians(55), 0, math.radians(-35))
    scene.collection.objects.link(sun)
    ground = bpy.data.meshes.new("sol")
    s = 2000
    ground.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    ground.materials.append(material("sol", (120, 146, 84)))
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.lens = 50
    cam.data.clip_end = 5000
    cam.location = (target[0], target[1] - distance, height)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def build_preview():
    reset()
    # (type de devanture ou None, étages, cheminée)
    specs = [("boulangerie", 2, True), ("forge", 3, False), ("apothicaire", 4, True),
             ("tisserand", 5, False), ("fleuriste", 3, True), (None, 2, False)]
    for i, (kind, floors, chem) in enumerate(specs):
        build_variant(f"ville{i}", (i - 2.5) * 34, floors, kind, chem)
    os.makedirs(PREVIEW, exist_ok=True)
    render_warm(os.path.join(PREVIEW, "ville_variantes.png"), (0, 0, 42), 360, 60, (1800, 900))


def main():
    report = export_boutiques()
    write_json()
    build_preview()
    print(f"BOUTIQUES devantures={len(report)} triangles_max={max(report.values())}")


main()
