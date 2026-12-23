"""Rend, pour un arbre et une maison, la version complète et la version LOD1 (GLB de art/export/carte), de près et de loin.

Usage : bash tools/blender_run.sh tools/studio/lod_compare_blender.py -- <dossier_de_sortie>
Écrit <modele>_<plein|lod1>_<pres|loin>.png (512 x 512). « loin » = même cadrage reculé de DISTANCE_LOIN fois :
le modèle ne couvre alors que quelques dizaines de pixels, comme à l'écran à cette distance.
tools/studio/lod_compare_planche.py assemble ensuite la planche. Aucun envoi, aucun fichier du jeu modifié.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CARTE = os.path.join(RACINE, "art", "export", "carte")
MODELES = [
    ("Arbre_frene_01", "arbres_a"),
    ("sylvestres_maison", "archi_a"),
]
TAILLE = 512  # pixels
DISTANCE_LOIN = 8  # facteur de recul pour la vue lointaine
FOV_DEG = 40
SAMPLES = 24  # échantillons Cycles : suffisant pour juger la silhouette


def rendre(chemin_glb, sortie, facteur):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=chemin_glb)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    coins = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector((min(c.x for c in coins), min(c.y for c in coins), min(c.z for c in coins)))
    hi = Vector((max(c.x for c in coins), max(c.y for c in coins), max(c.z for c in coins)))
    centre = (lo + hi) / 2
    rayon = (hi - lo).length / 2
    scene = bpy.context.scene
    scene.render.resolution_x = scene.render.resolution_y = TAILLE
    # EEVEE exige un GPU, absent en mode headless : Cycles sur processeur.
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = False
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.72, 0.85, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    scene.world = world
    soleil = bpy.data.lights.new("soleil", "SUN")
    soleil.energy = 3.5
    obj_soleil = bpy.data.objects.new("soleil", soleil)
    obj_soleil.rotation_euler = (math.radians(50), 0, math.radians(35))
    scene.collection.objects.link(obj_soleil)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.angle = math.radians(FOV_DEG)
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    distance = rayon / math.tan(math.radians(FOV_DEG) / 2) * 1.15 * facteur
    direction = Vector((0.75, -1.0, 0.35)).normalized()
    cam.location = centre + direction * distance
    cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = sortie
    scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    sortie = args[0] if args else os.path.join(RACINE, "art", "preview", "carte_lods")
    os.makedirs(sortie, exist_ok=True)
    for nom, domaine in MODELES:
        for version, suffixe in (("plein", ""), ("lod1", "_LOD1")):
            glb = os.path.join(CARTE, domaine, f"{nom}{suffixe}.glb")
            for vue, facteur in (("pres", 1), ("loin", DISTANCE_LOIN)):
                rendre(glb, os.path.join(sortie, f"{nom}_{version}_{vue}.png"), facteur)


main()
