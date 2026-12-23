"""Generateur Blender de la faune sauvage d'Orrevane (37 especes, familles anatomiques).

Usage (jamais blender.exe, un seul Blender a la fois) :
    bash tools/blender_run.sh tools/monstres/faune_blender.py -- [--lot N | --ids a,b,c] [--sans-rendu]

Les modeles sont definis dans art/blender/faune/ (kit, outils, familles, especes). Ce script :
  * construit les animaux du lot (pieces `Monstre_<id>__<Articulation>__<role>`, une par couple articulation/couleur) ;
  * ecrit art/export/faune/faune_<lot>.glb (tous les animaux du lot) et fusionne art/export/faune/manifeste.json
    (pivots, centres des pieces, couleurs, triangles, hauteur : ce dont tools/studio/installer_faune.luau a besoin) ;
  * rend les planches de controle (art/preview/faune/lot_<N>_*.png) : echelle avec repere humain de 5 studs,
    puis profil et trois quarts de chaque animal. Rendus de 600 x 450 au plus, Cycles 24 echantillons.
AUCUN envoi a Roblox : le pilote envoie les GLB.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FAUNE_DIR = os.path.join(HERE, "..", "..", "art", "blender", "faune")
sys.path.insert(0, FAUNE_DIR)
sys.path.append(os.path.join(FAUNE_DIR, ".."))
import bmesh  # noqa: E402
import bpy  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

import faune_especes as especes  # noqa: E402
from common import material, reset, srgb_to_linear  # noqa: E402
from faune_kit import MAX_PIECES, SQUELETTES  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
EXPORT = os.path.join(ROOT, "art", "export", "faune")
PREVIEW = os.path.join(ROOT, "art", "preview", "faune")
TMP = os.path.join(os.environ.get("TMPDIR", "/tmp"), "faune_cellules")
HUMAIN = 5.0
CELLULE = (600, 450)


def construire(spec):
    animal = especes.construire(spec)
    animal.check()
    groupes = animal.finish(spec["k"])
    root = bpy.data.objects.new(animal.model, None)
    bpy.context.scene.collection.objects.link(root)
    pieces, tris = {}, 0
    for (art, role), bm in groupes.items():
        nom = "%s__%s__%s" % (animal.model, art, role)
        mesh = bpy.data.meshes.new(nom)
        bm.to_mesh(mesh)
        n = len(mesh.polygons)
        bm.free()
        rgb = animal.palette[role]
        mesh.materials.append(material("%s_%s" % (animal.id, role), rgb))
        obj = bpy.data.objects.new(nom, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.parent = root
        xs, ys, zs = zip(*(v.co for v in mesh.vertices))
        pieces[nom] = {"art": art, "role": role, "tris": n, "rgb": list(rgb),
                       "center": [round((max(c) + min(c)) / 2, 3) for c in (xs, ys, zs)]}
        tris += n
    assert len(pieces) <= MAX_PIECES, "%s : %d pieces (max %d)" % (animal.id, len(pieces), MAX_PIECES)
    xs, ys, zs = zip(*(v.co for o in root.children for v in o.data.vertices))
    dims = [max(c) - min(c) for c in (xs, ys, zs)]
    manifeste = {
        "id": animal.id, "model": animal.model, "morphotype": animal.morpho, "famille": spec["famille"],
        "hauteur": round(dims[2], 3), "longueur": round(dims[1], 3), "largeur": round(dims[0], 3),
        "tris": tris, "pieces_n": len(pieces),
        "ordre_squelette": ["Racine"] + SQUELETTES[animal.morpho],
        "pivots": {k: [round(c, 3) for c in v] for k, v in animal.pivots.items()},
        "pieces": pieces,
        "repere": "Blender : Z haut, avant -Y, gauche +X, origine Racine (sol, centre de la boite). "
                  "Roblox = (-x, z, y) : avant -Z, haut +Y, gauche -X. 1 unite = 1 stud.",
    }
    return root, manifeste


def repere_humain(x):
    mat = material("repere_humain", (214, 92, 76))
    bpy.ops.mesh.primitive_cylinder_add(radius=0.8, depth=HUMAIN - 1.3, vertices=12, location=(x, 0, (HUMAIN - 1.3) / 2))
    bpy.context.active_object.data.materials.append(mat)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.55, segments=12, ring_count=8, location=(x, 0, HUMAIN - 0.65))
    bpy.context.active_object.data.materials.append(mat)


def decor():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 40
    scene.cycles.use_denoising = False
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.62, 0.70, 0.82, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 2.4
    sun.data.angle = math.radians(12)
    sun.rotation_euler = (math.radians(50), math.radians(8), math.radians(-40))
    scene.collection.objects.link(sun)
    sol = bpy.data.meshes.new("sol")
    s = 3000
    sol.from_pydata([(-s, -s, -0.02), (s, -s, -0.02), (s, s, -0.02), (-s, s, -0.02)], [], [(0, 1, 2, 3)])
    sol.materials.append(material("sol", (118, 128, 98)))
    scene.collection.objects.link(bpy.data.objects.new("sol", sol))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.data.clip_end = 3000
    cam.data.clip_start = 0.01
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam


def boite(root):
    bpy.context.view_layer.update()
    pts = [root.matrix_world @ v.co for o in root.children for v in o.data.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def photo(cam, lo, hi, azimut, elev, chemin, marge=1.12, res=CELLULE, largeur_min=0.0):
    """Cadre la boite (lo, hi) vue sous l'azimut (0 = profil, camera du cote droit de l'animal) et l'elevation."""
    centre = (lo + hi) / 2
    az, el = math.radians(azimut), math.radians(elev)
    direction = Vector((-math.cos(az) * math.cos(el), -math.sin(az) * math.cos(el), math.sin(el)))
    cam.location = centre + direction * 400
    cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    droite = cam.matrix_world.to_3x3() @ Vector((1, 0, 0))
    haut = cam.matrix_world.to_3x3() @ Vector((0, 1, 0))
    coins = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
    ex = max((c - centre).dot(droite) for c in coins) * 2
    ey = max((c - centre).dot(haut) for c in coins) * 2
    ratio = res[0] / res[1]
    cam.data.ortho_scale = max(ex, ey * ratio, largeur_min) * marge
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = chemin
    bpy.ops.render.render(write_still=True)


def assembler(fichiers, colonnes, chemin, taille):
    from PIL import Image  # noqa: PLC0415  (Pillow est dans le Python systeme, pas dans Blender : repli plus bas)
    lignes = (len(fichiers) + colonnes - 1) // colonnes
    feuille = Image.new("RGB", (colonnes * taille[0], lignes * taille[1]))
    for i, f in enumerate(fichiers):
        feuille.paste(Image.open(f), ((i % colonnes) * taille[0], (i // colonnes) * taille[1]))
    feuille.save(chemin)


def assembler_blender(fichiers, colonnes, chemin, taille):
    """Assemblage sans Pillow : pixels via numpy (inclus dans Blender)."""
    import numpy as np  # noqa: PLC0415
    lignes = (len(fichiers) + colonnes - 1) // colonnes
    w, h = taille
    out = np.zeros((lignes * h, colonnes * w, 4), dtype=np.float32)
    for i, f in enumerate(fichiers):
        img = bpy.data.images.load(f)
        arr = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)  # lignes du bas vers le haut
        r, c = divmod(i, colonnes)
        y0 = (lignes - 1 - r) * h
        out[y0:y0 + h, c * w:(c + 1) * w] = arr
        bpy.data.images.remove(img)
    res = bpy.data.images.new("planche", colonnes * w, lignes * h)
    res.pixels = out.ravel().tolist()
    res.filepath_raw = chemin
    res.file_format = "PNG"
    res.save()
    bpy.data.images.remove(res)


def main():
    opts = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    lot, ids, rendu = None, None, True
    if "--lot" in opts:
        lot = int(opts[opts.index("--lot") + 1])
    if "--ids" in opts:
        ids = opts[opts.index("--ids") + 1].split(",")
    if "--sans-rendu" in opts:
        rendu = False
    liste = especes.liste(lot, ids)
    nom_lot = "lot_%02d" % lot if lot is not None else "essai"
    os.makedirs(EXPORT, exist_ok=True)
    os.makedirs(PREVIEW, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    reset()
    racines, manifestes = [], {}
    for spec in liste:
        root, m = construire(spec)
        racines.append((spec, root))
        manifestes[spec["id"]] = m
        print("%-16s %-12s tris %4d  pieces %2d  hauteur %.2f  longueur %.2f  largeur %.2f" % (
            spec["id"], spec["famille"], m["tris"], m["pieces_n"], m["hauteur"], m["longueur"], m["largeur"]))
    # export GLB groupe : les animaux sont poses a l'origine, un par fichier de lot -> decales de 40 studs en X
    for i, (spec, root) in enumerate(racines):
        root.location = (i * 40.0, 0, 0)
    bpy.ops.object.select_all(action="DESELECT")
    for _, root in racines:
        root.select_set(True)
        for c in root.children:
            c.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=os.path.join(EXPORT, nom_lot + ".glb"), export_format="GLB", use_selection=True)
    for i, (spec, root) in enumerate(racines):
        root.location = (0, 0, 0)
    chemin_manifeste = os.path.join(EXPORT, "manifeste.json")
    total = {}
    if os.path.exists(chemin_manifeste):
        with open(chemin_manifeste, encoding="utf-8") as f:
            total = json.load(f)
    for k, m in manifestes.items():
        m["fichier"] = nom_lot + ".glb"
        m["decalage_x_dans_le_fichier"] = [s["id"] for s, _ in racines].index(k) * 40.0
        total[k] = m
    with open(chemin_manifeste, "w", encoding="utf-8") as f:
        json.dump(total, f, indent=1, ensure_ascii=False)
    if not rendu:
        return
    cam = decor()
    # 1) echelle : tous les animaux du lot en ligne (face a droite), repere humain de 5 studs a gauche
    repere_humain(0.0)
    humain = [o for o in bpy.data.objects if o.name.startswith(("Cylinder", "Sphere"))]
    curseur = -3.0
    for spec, root in racines:
        root.location = (0, 0, 0)
        lo, hi = boite(root)
        root.location = (0, curseur - hi.y, 0)  # l'arriere (hi.y) au curseur, l'avant (lo.y) plus loin vers -Y
        curseur -= (hi.y - lo.y) + 1.4
    photo(cam, Vector((-1, curseur, 0)), Vector((1, 1.0, HUMAIN)), 0, 6,
          os.path.join(PREVIEW, nom_lot + "_echelle.png"), marge=1.04, res=(1200, 420))
    for o in humain:
        bpy.data.objects.remove(o)
    # 2) cellules : un animal par case, loin les uns des autres
    cellules = {"profil": [], "trois_quarts": [], "dessus": []}
    for i, (spec, root) in enumerate(racines):
        root.location = (0, 0, 0)
        lo, hi = boite(root)
        root.location = (i * 60.0 - (lo.x + hi.x) / 2, 0, 0)
        lo, hi = boite(root)
        for vue, az, el in (("profil", 0, 8), ("trois_quarts", 38, 16), ("dessus", 30, 58)):
            f = os.path.join(TMP, "%s_%s_%s.png" % (nom_lot, spec["id"], vue))
            photo(cam, lo, hi, az, el, f)
            cellules[vue].append(f)
    for vue, fichiers in cellules.items():
        try:
            assembler(fichiers, 3, os.path.join(PREVIEW, "%s_%s.png" % (nom_lot, vue)), CELLULE)
        except ImportError:
            assembler_blender(fichiers, 3, os.path.join(PREVIEW, "%s_%s.png" % (nom_lot, vue)), CELLULE)
    print("planches :", PREVIEW)


if __name__ == "__main__":
    main()
